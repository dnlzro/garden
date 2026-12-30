# Prints a reason not to reboot if comin is busy, or if its last deployment
# failed.

if ! status=$(comin status --json 2>/dev/null); then
	echo "comin isn't responding"
	exit 0
fi
state=$(jq --raw-output '
	if .builder.is_evaluating or .builder.is_building or .deployer.is_deploying then "busy"
	else .deployer.deployment.status // "unknown" end' <<<"$status")
case $state in
done) ;;
busy) echo "comin is busy" ;;
*) echo "comin's last deployment didn't succeed (its status is \"$state\")" ;;
esac
