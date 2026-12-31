#!/bin/bash
# Equilibrium runs of the 31-bead chain for b = 0.5, 1.0 and 2.0, one after the other.
#
#   bash run_equilibrium.sh              all three cases
#   bash run_equilibrium.sh 0.5          only b = 0.5   (also: 1.0, 2.0, or several: 0.5 1.0)
#
# Settings that can be changed on the command line, for example:
#   NP=32 LMP=/path/to/lmp_mpi NRUN=10000000 bash run_equilibrium.sh 2.0
#
# Files written for each case, for example b = 0.5:
#   p31_b0.5.xyz   trajectory of the chain       z.start_b0.5.<step>.1   restart files
#   log.b0.5       LAMMPS log

LMP=${LMP:-lmp_mpi}              # LAMMPS program
NP=${NP:-16}                     # number of processors
NRUN=${NRUN:-5000000}            # time steps
NRESTART=${NRESTART:-1000000}    # steps between restart files

cd "$(dirname "$0")" || exit 1
if [ $# -eq 0 ]; then set -- 0.5 1.0 2.0; fi

for b in "$@"; do
    case $b in
        0.5)    b=0.5; app=16.5;  data=data_31.txt;    skin=0.3 ;;
        1|1.0)  b=1.0; app=55.0;  data=data_31.txt;    skin=0.3 ;;
        2|2.0)  b=2.0; app=175.0; data=data_31new.txt; skin=2.0 ;;
        *)      echo "unknown b = $b (use 0.5, 1.0 or 2.0)"; exit 1 ;;
    esac
    name=b$b
    if [ -e "p31_$name.xyz" ]; then
        echo "p31_$name.xyz already exists: move it away first, so it is not overwritten"; exit 1
    fi
    echo "b = $b, a_pp = $app, data file $data, $NRUN steps, $NP processors"
    mpirun -np "$NP" "$LMP" -in in.equilibrium -log "log.$name" \
        -var b "$b" -var app "$app" -var datafile "$data" -var skin "$skin" \
        -var name "$name" -var nrun "$NRUN" -var nrestart "$NRESTART" > "screen.$name" 2>&1 \
        || { echo "b = $b failed, see log.$name and screen.$name"; exit 1; }
    echo "b = $b finished"
done
