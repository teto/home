# desktops run the script straight from bin/, this is to push it to the VPS
{
  writeScriptBin,
  fish,
  lib,
}:
writeScriptBin "wait-cache" ''
  #!${lib.getExe fish}
  exec ${lib.getExe fish} ${../../../bin/wait-cache.fish} $argv
''
