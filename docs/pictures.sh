# Takes the README pictures with sample data: TMP_ROOT=/some/dir LIMIT=170 tests/desk.sh 2560x1440 docs/pictures.sh
# then: python3 docs/pictures.py /some/dir/desk-pictures/shots
. "$R/tests/lib.sh"
one() { set_ "$2" 1.1; show; sleep .4; [ -z "$3" ] || { xdotool type "$3"; sleep .5; }; shot "$1"; hide; }
q "Object.assign($A,{look:'calm',theme:'dark',accent:'arc',tint:'off',shape:'grid'})"
one calm ""
one calm-light "$A.theme='light'"
one search-light "" libre
one tiles-light "$A.iconStyle='tiles'"
one tiles "$A.theme='dark'"
one search "$A.iconStyle='desktop'" libre
one calm-paper "$A.theme='paper';$A.accent='ember'"
one detailed-paper "$A.look='full'"
one detailed-light "$A.theme='light';$A.accent='arc'"
one detailed "$A.theme='dark';$A.shape='columns'"
one tint "$A.shape='grid';$A.accent='iris';$A.tint='strong'"
one full "$A.accent='arc';$A.tint='off';$A.view='full'"
one full-light "$A.look='calm';$A.theme='light'"
set_ "$A.view='window'" 1.1; for t in light dark; do set_ "$A.theme='$t'" 1.1; show; q "$D.openPanel()"; sleep .4; shot "settings-$t"; hide; done
q "$A.look='full';$A.view='window'"
for t in dark light; do for a in arc ember fern cobalt iris rose; do one "accent-$t-$a" "$A.theme='$t';$A.accent='$a'"; done; done
