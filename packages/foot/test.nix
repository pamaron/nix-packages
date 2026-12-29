{
  runCommand,
  makeFontsConf,
  dejavu_fonts,
  sway-unwrapped,
  foot,
}:
runCommand "foot-fullscreen-padding-test"
  {
    nativeBuildInputs = [
      sway-unwrapped
      foot
    ];
    FONTCONFIG_FILE = makeFontsConf { fontDirectories = [ dejavu_fonts ]; };
  }
  ''
    export HOME=$TMPDIR
    bash ${./test.sh}
    touch $out
  ''
