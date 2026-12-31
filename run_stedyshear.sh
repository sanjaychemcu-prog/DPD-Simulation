#!/bin/bash
# Steady shear of the 31-bead chain. Run run_equilibrium.sh first.
#
#   bash run_stedyshear.sh 0.5              b = 0.5, all Wi (3 10 30 100 300)
#   bash run_stedyshear.sh 2.0 10           b = 2.0, only Wi = 10
#   bash run_stedyshear.sh 1.0 3 30         b = 1.0, Wi = 3 and 30
#
# Settings that can be changed on the command line, for example:
#   NP=32 LMP=/path/to/lmp_mpi STRAIN=500 START=z.start_b2.0.4000000.1 bash run_stedyshear.sh 2.0 10
#   (K=... and DT=... replace the bond stiffness and time step of the table below;
#    NRUN=... sets the number of steps directly instead of the total strain)
#
# Files written for each case, for example b = 0.5, Wi = 10:
#   p31_shear_b0.5_wi10.xyz   trajectory of the chain        log.shear_b0.5_wi10   LAMMPS log

LMP=${LMP:-lmp_mpi}          # LAMMPS program
NP=${NP:-16}                 # number of processors
STRAIN=${STRAIN:-900}        # total shear strain of each run

cd "$(dirname "$0")" || exit 1
if [ $# -eq 0 ]; then echo "usage: bash run_stedyshear.sh <b: 0.5, 1.0 or 2.0> [Wi ...]"; exit 1; fi

# table: "Wi:bond stiffness:time step"; a Wi in between uses the next higher row
case $1 in
    0.5)    b=0.5; app=16.5;  tau=15.4;   skin=0.3
            table="3:5000:0.001 10:5000:0.001 30:30000:0.0003 100:30000:0.0001 300:100000:0.00001" ;;
    1|1.0)  b=1.0; app=55.0;  tau=63.2;   skin=0.3
            table="3:5000:0.001 10:5000:0.0003 30:25000:0.0001 100:50000:0.00003 300:100000:0.000003" ;;
    2|2.0)  b=2.0; app=175.0; tau=256.95; skin=2.0
            table="3:5000:0.001 10:5000:0.001 30:30000:0.0003 100:50000:0.0001 300:50000:0.00003" ;;
    *)      echo "unknown b = $1 (use 0.5, 1.0 or 2.0)"; exit 1 ;;
esac
shift
if [ $# -eq 0 ]; then set -- 3 10 30 100 300; fi

start=${START:-z.start_b$b.5000000.1}
if [ ! -e "$start" ]; then
    echo "$start not found: run  bash run_equilibrium.sh $b  first, or give another file with START="; exit 1
fi

for wi in "$@"; do
    srate=$(awk -v w="$wi" -v t="$tau" 'BEGIN{ if (w + 0 > 0) printf "%.9f", w / t }')
    if [ -z "$srate" ]; then echo "Wi = $wi is not a positive number"; exit 1; fi
    row=$(awk -v w="$wi" -v t="$table" 'BEGIN{ n = split(t, r, " "); for (i = 1; i <= n; i++) { split(r[i], c, ":"); if (w + 0 <= c[1] + 0) { print c[2], c[3]; exit } } }')
    k=${K:-${row% *}}; dt=${DT:-${row#* }}
    if [ -z "$k" ] || [ -z "$dt" ]; then
        echo "Wi = $wi is above 300: give the bond stiffness and time step with K= and DT="; exit 1
    fi
    # rounded up to a multiple of 1000 steps
    nrun=${NRUN:-$(awk -v s="$STRAIN" -v e="$srate" -v d="$dt" 'BEGIN{ n = s / (e * d * 1000); m = int(n); if (m < n) m++; printf "%.0f", 1000 * m }')}
    name=b${b}_wi$wi
    if [ -e "p31_shear_$name.xyz" ]; then
        echo "p31_shear_$name.xyz already exists: move it away first, so it is not overwritten"; exit 1
    fi
    echo "b = $b, Wi = $wi, a_pp = $app, K = $k, time step $dt, shear rate $srate, start $start, $nrun steps, $NP processors"
    mpirun -np "$NP" "$LMP" -in in.shear -log "log.shear_$name" \
        -var b "$b" -var app "$app" -var K "$k" -var dt "$dt" -var start "$start" -var skin "$skin" \
        -var name "$name" -var srate "$srate" -var nrun "$nrun" > "screen.shear_$name" 2>&1 \
        || { echo "b = $b, Wi = $wi failed, see log.shear_$name and screen.shear_$name"; exit 1; }
    echo "b = $b, Wi = $wi finished"
done
