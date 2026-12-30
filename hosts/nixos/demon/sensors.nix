# Super I/O fan tach and voltages on the ASUS X870E.
{pkgs, ...}: {
  boot.kernelModules = ["nct6775"];
  # ASUS hides the NCT chip behind ACPI, so nct6775 only binds with this.
  boot.kernelParams = ["acpi_enforce_resources=lax"];
  environment.systemPackages = [pkgs.lm_sensors];
}
