#!/bin/bash
#SBATCH -p main
#SBATCH -n64
#SBATCH -o o.out
#SBATCH -e e.err

if [ -z "$1" ]; then
  echo "Usage: $0 <N>"
  exit 1
fi

N=$1
module load openmpi/4.0
mpicc -o main main.c

> o_$N.out

for NP in 1 2 4 8 16 32 64
do
  echo "Running with $NP processes" >> o_$N.out
  mpirun -np $NP ./main $N >> o_$N.out 2>> e_$N.err
done
