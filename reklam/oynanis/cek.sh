D=/tmp/claude-0/s/343857946223/scratchpad/oyn
for s in "$@"; do
  rm -rf $D/pr_$s; cp -r $D/profil_hazir $D/pr_$s; mkdir -p $D/kayit/$s
  ( cd $D/p/Meydan47_Godot; XDG_DATA_HOME=$D/pr_$s xvfb-run -a -s "-screen 0 1080x1920x24" $D/../godot --rendering-driver opengl3 --resolution 1080x1920 --fixed-fps 60 --write-movie $D/kayit/$s.avi -s gez.gd -- $D/kayit/$s $D/sen/$s.txt --telefon > $D/kayit/$s.log 2>&1; echo "cikis $?" >> $D/kayit/$s.log ) 
done
