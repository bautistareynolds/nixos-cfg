# System-level browser policy. The browsers themselves are installed in home/sun.
{
  # Chrome runs with --enable-blink-features=MiddleClickAutoscroll (see home/sun);
  # this policy hides the "unsupported command-line flag" warning bar that causes.
  # Side effect: Chrome shows "Managed by your organization" in its menu.
  environment.etc."opt/chrome/policies/managed/flags.json".text = builtins.toJSON {
    CommandLineFlagSecurityWarningsEnabled = false;
  };
}
