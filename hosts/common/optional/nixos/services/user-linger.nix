# Lingers the primary user, so their units run from boot on hosts nobody stays logged into; every unit wanting default.target starts then too.
{config, ...}: {
  users.users.${config.hostSpec.primaryUsername}.linger = true;
}
