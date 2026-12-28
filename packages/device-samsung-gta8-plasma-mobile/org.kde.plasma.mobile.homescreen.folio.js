// The home screen of a new user: the applications of the image in the dock.
const applications = ['mobile.plasmasettings', 'qmlkonsole', 'dolphin'];
const favourites = applications.map((name) => ({
  storageId: `org.kde.${name}.desktop`,
  type: 'application',
}));
applet.writeConfig('Favourites', JSON.stringify(favourites));
applet.writeConfig('Pages', '[[]]');
applet.reloadConfig();
