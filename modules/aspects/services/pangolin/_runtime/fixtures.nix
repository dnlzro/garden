# services.pangolin.runtime settings that the VM test in ./checks.nix applies
{
  org = {
    org_id = "default";
    name = "Default";
    subnet = "100.90.128.0/24";
    utility_subnet = "100.96.128.0/24";
  };

  # A site; i.e., a machine that runs Newt to connect to Pangolin
  site.home = {
    nice_id = "home";
    # Pangolin wants exactly 15 lowercase letters and digits
    #
    # NOTE: We pick its Newt ID and secret ourselves (rather than letting
    # Pangolin make them up) so the machine running Newt can be set up with them
    # ahead of time.
    newt_id = "homenewtid00000";
    newt_secretFile = "/etc/pangolin-site-home-secret";
  };

  # Web services Pangolin makes public
  resource = {
    wiki = {
      name = "Wiki";
      subdomain = "wiki";
      # Which domain the subdomain goes under
      #
      # NOTE: NixOS's Pangolin module lists baseDomain in Pangolin's config under
      # the name "domain1", and Pangolin uses that name as the domain's ID; i.e.,
      # this resource ends up at wiki.<baseDomain>
      domain_id = "domain1";
      # Disable Pangolin's login page; i.e., the app handles its own
      # authentication
      sso = false;
      # Check the rules below for each request
      apply_rules = true;
    };
    photos = {
      name = "Photos";
      subdomain = "photos";
      domain_id = "domain1";
      sso = false;
    };
  };

  # Wiki lets anyone see /public and what's under it, and nothing else. Rules
  # are checked in order of priority, lowest first.
  resource_rule = {
    wiki-public = {
      resource_id = "wiki";
      action = "ACCEPT";
      match = "PATH";
      value = "/public/*";
      priority = 1;
    };
    wiki-rest = {
      resource_id = "wiki";
      action = "DROP";
      match = "PATH";
      value = "/*";
      priority = 2;
    };
  };

  # A private service, only for devices running Pangolin's clients. Its site
  # serves it over HTTPS, with a certificate it gets from Pangolin.
  site_resource.notes = {
    name = "Notes";
    site_id = "home";
    mode = "http";
    domain_id = "domain1";
    subdomain = "notes";
    ssl = true;
    scheme = "http";
    destination = "127.0.0.1";
    destination_port = 3003;
  };

  # A machine client; i.e., a device running Pangolin's CLI, with its own ID
  # and secret rather than someone's account
  client.laptop = {
    name = "Laptop";
    # NOTE: As with the site's Newt credentials, we pick the client's ID and
    # secret ourselves, so the device can be set up with them ahead of time
    olm_id = "laptopolmid0000";
    secretFile = "/etc/pangolin-client-laptop-env";
  };

  site_resource_client.laptop-notes = {
    site_resource_id = "notes";
    client_id = "laptop";
  };

  # Where Pangolin sends each service's traffic; i.e., a port on the site
  target = {
    wiki = {
      resource_id = "wiki";
      site_id = "home";
      method = "http";
      ip = "127.0.0.1";
      port = 3000;
    };
    photos = {
      resource_id = "photos";
      site_id = "home";
      method = "http";
      ip = "127.0.0.1";
      port = 3001;
    };
  };
}
