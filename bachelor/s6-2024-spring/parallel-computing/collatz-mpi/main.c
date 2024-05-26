#include <mpi.h>
#include <stdio.h>
#include <stdlib.h>

int collatz(int n) {
    int steps = 0;
    while (n > 1) {
        if (n % 2 == 0) {
            n = n / 2;
        } else {
            n = 3 * n + 1;
        }
        steps++;
    }
    return steps;
}

int main(int argc, char **argv) {
    MPI_Init(&argc, &argv);

    int rank;
    int size;
    MPI_Comm_rank(MPI_COMM_WORLD, &rank);
    MPI_Comm_size(MPI_COMM_WORLD, &size);

    if (argc != 2) {
        if (rank == 0) {
            printf("Usage: %s N\n", argv[0]);
        }
        MPI_Finalize();
        return 1;
    }

    int N = atoi(argv[1]);

    int local_start = rank * (N / size) + (rank < N % size ? rank : N % size);
    int local_end = local_start + (N / size) + (rank < N % size ? 1 : 0);

    int global_max_steps = 0;

    int local_max_steps = 0;
    double start_time = MPI_Wtime();

    for (int i = local_start; i < local_end; i++) {
        int steps = collatz(i);
        if (steps > local_max_steps) {
            local_max_steps = steps;
        }
    }

    double end_time = MPI_Wtime();
    double local_elapsed = end_time - start_time;

    if (rank == 0) {
        int max_steps = local_max_steps;
        for (int i = 1; i < size; i++) {
            int recv_steps;
            MPI_Recv(&recv_steps, 1, MPI_INT, i, 0, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
            if (recv_steps > max_steps) {
                max_steps = recv_steps;
            }
        }
        global_max_steps = max_steps;
    } else {
        MPI_Send(&local_max_steps, 1, MPI_INT, 0, 0, MPI_COMM_WORLD);
    }

    if (rank == 0) {
        printf("Maximum Collatz steps: %d\n", global_max_steps);
        printf("Time taken: %f seconds\n", local_elapsed);
    }

    MPI_Finalize();
    return 0;
}
