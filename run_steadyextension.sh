#!/bin/bash
# Steady uniaxial extension of the 31-bead chain. Run run_equilibrium.sh first.
#
#   bash run_steadyextension.sh 0.5              b = 0.5, all Wi (1 2 3 5 7 10 12.5 15)
#   bash run_steadyextension.sh 2.0 5            b = 2.0, only Wi = 5
#   bash run_steadyextension.sh 1.0 1 3 20       b = 1.0, Wi = 1, 3 and 20
#
# Settings that can be changed on the command line, for example:
#   NP=32 LMP=/path/to/lmp_mpi STRAIN=40 START=z.start_b2.0.4000000.1 bash run_steadyextension.sh 2.0 5
#   (NRUN=... sets the number of steps directly instead of the total strain)
#
# Files written for each case, for example b = 0.5, Wi = 5:
#   p31_b0.5_wi5.xyz   trajectory of the chain        log.b0.5_wi5   LAMMPS log

LMP=${LMP:-lmp_mpi}          # LAMMPS program (with the UEF package)
NP=${NP:-16}                 # number of processors
STRAIN=${STRAIN:-30}         # total Hencky strain of each run

cd "$(dirname "$0")" || exit 1
if [ $# -eq 0 ]; then echo "usage: bash run_steadyextension.sh <b: 0.5, 1.0 or 2.0> [Wi ...]"; exit 1; fi

case $1 in
    0.5)    b=0.5; app=16.5;  tau=15.4;   skin=0.3 ;;
    1|1.0)  b=1.0; app=55.0;  tau=63.2;   skin=0.3 ;;
    2|2.0)  b=2.0; app=170.0; tau=256.95; skin=2.0 ;;
    *)      echo "unknown b = $1 (use 0.5, 1.0 or 2.0)"; exit 1 ;;
esac
shift
if [ $# -eq 0 ]; then set -- 1 2 3 5 7 10 12.5 15; fi

start=${START:-z.start_b$b.5000000.1}
if [ ! -e "$start" ]; then
    echo "$start not found: run  bash run_equilibrium.sh $b  first, or give another file with START="; exit 1
fi

for wi in "$@"; do
    erate=$(awk -v w="$wi" -v t="$tau" 'BEGIN{ if (w + 0 > 0) printf "%.9f", w / t }')
    if [ -z "$erate" ]; then echo "Wi = $wi is not a positive number"; exit 1; fi
    # time step 0.001; rounded up to a multiple of 1000 steps
    nrun=${NRUN:-$(awk -v s="$STRAIN" -v e="$erate" 'BEGIN{ n = s / e; k = int(n); if (k < n) k++; printf "%d", 1000 * k }')}
    name=b${b}_wi$wi
    if [ -e "p31_$name.xyz" ]; then
        echo "p31_$name.xyz already exists: move it away first, so it is not overwritten"; exit 1
    fi
    echo "b = $b, Wi = $wi, a_pp = $app, strain rate $erate, start $start, $nrun steps, $NP processors"
    mpirun -np "$NP" "$LMP" -in in.steadyextension -log "log.$name" \
        -var b "$b" -var app "$app" -var start "$start" -var skin "$skin" \
        -var name "$name" -var erate "$erate" -var nrun "$nrun" > "screen.$name" 2>&1 \
        || { echo "b = $b, Wi = $wi failed, see log.$name and screen.$name"; exit 1; }
    echo "b = $b, Wi = $wi finished"
done
