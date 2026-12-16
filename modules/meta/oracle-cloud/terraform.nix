{
  config,
  garden,
  lib,
  self,
  ...
}:
let
  cfg = config.garden.oracle-cloud;

  ref = expr: "\${${expr}}";

  required =
    name:
    if cfg.${name} == null then
      throw "provision-oracle-cloud: set garden.oracle-cloud.${name} (in pleasance) first"
    else
      cfg.${name};

  compartment_id = required "tenancy";

  # Every user's public SSH key. Oracle's Ubuntu image authorizes them for
  # `ubuntu`, so nixos-anywhere can sign in and replace it.
  userKeys = lib.pipe garden.users [
    (map (user: user.keys.ssh.pub))
    lib.unique
    (lib.filter builtins.pathExists)
    (map (pub: lib.trim (builtins.readFile pub)))
  ];

  # Ports the host's NixOS firewall opens (on every interface), as
  # [{ protocol, min, max }]
  openPorts =
    host:
    let
      firewall = self.nixosConfigurations.${host.name}.config.networking.firewall;
      forProtocol =
        protocol: ports: ranges:
        map (port: {
          inherit protocol;
          min = port;
          max = port;
        }) ports
        ++ map (range: {
          inherit protocol;
          min = range.from;
          max = range.to;
        }) ranges;
    in
    lib.optionals firewall.enable (
      forProtocol "tcp" firewall.allowedTCPPorts firewall.allowedTCPPortRanges
      ++ forProtocol "udp" firewall.allowedUDPPorts firewall.allowedUDPPortRanges
    );

  protocolNumbers = {
    tcp = "6";
    udp = "17";
  };

  hostResources =
    host:
    let
      inherit (host) name;
      settings = host.settings.core.oracle-cloud;
      nsg = "oci_core_network_security_group.${name}";
    in
    {
      oci_core_network_security_group.${name} = {
        inherit compartment_id;
        vcn_id = ref "oci_core_vcn.garden.id";
        display_name = name;
      };

      oci_core_network_security_group_security_rule = lib.listToAttrs (
        map (
          rule:
          lib.nameValuePair "${name}-${rule.protocol}-${toString rule.min}" {
            network_security_group_id = ref "${nsg}.id";
            direction = "INGRESS";
            protocol = protocolNumbers.${rule.protocol};
            source = "0.0.0.0/0";
            source_type = "CIDR_BLOCK";
            "${rule.protocol}_options".destination_port_range = {
              inherit (rule) min max;
            };
          }
        ) (openPorts host)
      );

      oci_core_instance.${name} = {
        inherit compartment_id;
        availability_domain = ref "data.oci_identity_availability_domains.all.availability_domains[0].name";
        display_name = name;
        shape = "VM.Standard.A1.Flex";
        shape_config = {
          inherit (settings) ocpus;
          memory_in_gbs = settings.memoryGBs;
        };
        create_vnic_details = {
          subnet_id = ref "oci_core_subnet.public.id";
          assign_public_ip = true;
          hostname_label = name;
          nsg_ids = [ (ref "${nsg}.id") ];
        };
        source_details = {
          source_type = "image";
          source_id = ref "data.oci_core_images.ubuntu.images[0].id";
        }
        // lib.optionalAttrs (settings.bootVolumeGBs != null) {
          boot_volume_size_in_gbs = settings.bootVolumeGBs;
        };
        metadata.ssh_authorized_keys = lib.concatLines userKeys;
        # Ubuntu is only there until install-host replaces it, so a newer image
        # or new SSH keys mustn't make OpenTofu replace the VM
        lifecycle.ignore_changes = [
          "source_details"
          "metadata"
        ];
      };
    };
in
{
  flake.terraform.oracle-cloud = {
    terraform = {
      required_providers.oci.source = "oracle/oci";
      # provision-oracle-cloud points this at a state file in Pleasance
      backend.local = { };
    };

    # provision-oracle-cloud sets these from the decrypted API key
    variable = {
      oci_private_key = {
        type = "string";
        sensitive = true;
      };
      oci_fingerprint.type = "string";
    };

    provider.oci = {
      region = required "region";
      tenancy_ocid = required "tenancy";
      user_ocid = required "user";
      private_key = ref "var.oci_private_key";
      fingerprint = ref "var.oci_fingerprint";
    };

    data = {
      oci_identity_availability_domains.all = { inherit compartment_id; };
      oci_core_images.ubuntu = {
        inherit compartment_id;
        operating_system = "Canonical Ubuntu";
        operating_system_version = "24.04";
        shape = "VM.Standard.A1.Flex";
        sort_by = "TIMECREATED";
        sort_order = "DESC";
      };
    };

    resource = lib.foldl' lib.recursiveUpdate {
      oci_core_vcn.garden = {
        inherit compartment_id;
        display_name = "garden";
        cidr_blocks = [ "10.0.0.0/16" ];
        dns_label = "garden";
      };

      oci_core_internet_gateway.garden = {
        inherit compartment_id;
        display_name = "garden";
        vcn_id = ref "oci_core_vcn.garden.id";
      };

      oci_core_default_route_table.garden = {
        manage_default_resource_id = ref "oci_core_vcn.garden.default_route_table_id";
        route_rules = [
          {
            destination = "0.0.0.0/0";
            destination_type = "CIDR_BLOCK";
            network_entity_id = ref "oci_core_internet_gateway.garden.id";
          }
        ];
      };

      # Ports are opened per host (above). This lets all traffic out, and only
      # lets in ICMP "fragmentation needed" (type 3, code 4), which path MTU
      # discovery needs.
      oci_core_default_security_list.garden = {
        manage_default_resource_id = ref "oci_core_vcn.garden.default_security_list_id";
        egress_security_rules = [
          {
            destination = "0.0.0.0/0";
            protocol = "all";
          }
        ];
        ingress_security_rules = [
          {
            source = "0.0.0.0/0";
            protocol = "1";
            icmp_options = {
              type = 3;
              code = 4;
            };
          }
        ];
      };

      oci_core_subnet.public = {
        inherit compartment_id;
        display_name = "public";
        vcn_id = ref "oci_core_vcn.garden.id";
        cidr_block = "10.0.0.0/24";
        dns_label = "public";
      };
    } (map hostResources cfg.hosts);

    output.public_ips.value = lib.listToAttrs (
      map (host: lib.nameValuePair host.name (ref "oci_core_instance.${host.name}.public_ip")) cfg.hosts
    );
  };
}
