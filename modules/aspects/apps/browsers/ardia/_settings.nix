{
  programs.ardia.settings = {
    # Layout
    sidebarSide = "right";
    addressBar = "sidebar";
    newTabPosition = "top";
    newTabButtonPosition = "top";
    # ⌘T opens the command bar rather than a New Tab page
    newTabOpens = "commandBar";
    # ⌘L opens the command bar in the middle of the window
    commandBarPlacement = "centred";

    # Look
    interfaceStyle = "classic";
    selectedTabGlow = "off";
    elementOutlines = false;
    sidebarTextContrast = "standard";
    # Remove border around page
    borderlessMode = true;
    # Darken light pages
    adaptiveDarkMode = true;

    # Tabs
    tabSwitcherView = "compactList";
    cmdClickCreatesTabGroup = true;
    # Shift-clicking a link doesn't open it in a Peek card
    peekModifier = "off";

    # Search
    searchEngine = "duckduckgo";
    searchSuggestions = false;
    commandBarHistory = false;

    # Warnings
    warnBeforeClosingWindow = false;
    warnBeforeClosingLastTab = false;
    warnBeforeClosingTabGroup = false;
    warnBeforeMovingTabsToProfile = false;
  };
}
