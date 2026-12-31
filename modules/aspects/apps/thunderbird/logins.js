// Runs at each start of Thunderbird, inside a block that defines `logins` (see
// ./_logins.nix)

// This script's own scope lacks these
const { console, IOUtils } = Cu.getGlobalForObject(Services);

const readPassword = async (path) => {
  const expanded = path.replace(/\$\{(\w+)\}/g, (_, name) =>
    Services.env.get(name),
  );
  const password = await IOUtils.readUTF8(expanded);
  return password.replace(/\r?\n$/, "");
};

const saveLogin = async ({ origin, realm, username, passwordFile }) => {
  const password = await readPassword(passwordFile);
  const saved = await Services.logins.searchLoginsAsync({
    origin,
    httpRealm: realm,
  });
  const existing = saved.find((login) => login.username === username);
  if (existing?.password === password) {
    return;
  }

  const login = Cc["@mozilla.org/login-manager/loginInfo;1"].createInstance(
    Ci.nsILoginInfo,
  );
  login.init(origin, null, realm, username, password, "", "");
  if (existing) {
    await Services.logins.modifyLoginAsync(existing, login);
  } else {
    await Services.logins.addLoginAsync(login);
  }
};

const saveLogins = async () => {
  for (const login of logins) {
    try {
      await saveLogin(login);
    } catch (error) {
      console.error(
        `Couldn't save the login for ${login.origin} from ${login.passwordFile}:`,
        error,
      );
    }
  }
};

// The password manager needs the profile, which isn't loaded yet
const observer = {
  observe() {
    Services.obs.removeObserver(observer, "final-ui-startup");
    // Hold up the first window, so accounts don't ask for a password that's
    // about to be saved
    let finished = false;
    saveLogins().finally(() => (finished = true));
    Services.tm.spinEventLoopUntilOrQuit(
      "thunderbird-logins",
      () => finished,
    );
  },
};
Services.obs.addObserver(observer, "final-ui-startup");
