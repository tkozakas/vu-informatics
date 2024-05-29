import argparse
import multiprocessing
import os
import random
import time
import logging
import networkx as nx
import pandas as pd

from backtracking import hamiltono_ciklas_backtracking
from probabilistic import hamiltono_ciklas_tikimybinis
from visualisation import sukurti_grafa, vizualizuoti_grafa, vizualizuoti_grafo_trukme, vizualizuoti_tiksluma

logging.basicConfig(level=logging.INFO, format='%(asctime)s [%(levelname)s] %(message)s')


def generuoti_atsitiktines_briaunas(n, m):
    briaunos = set()
    while len(briaunos) < m:
        u = random.randint(1, n)
        v = random.randint(1, n)
        if u != v:
            briaunos.add((u, v))
    return list(briaunos)


def skaityti_matrica_is_failo(failo_pavadinimas):
    with open(failo_pavadinimas, 'r') as f:
        matrica = [list(map(int, line.strip().split())) for line in f]
    return sukurti_grafa_is_matricos(matrica)


def sukurti_grafa_is_matricos(matrica):
    G = nx.Graph()
    n = len(matrica)
    for i in range(n):
        for j in range(n):
            if matrica[i][j] == 1:
                G.add_edge(i + 1, j + 1)
    return G


def palyginti_algoritmus(G, vizualizuoti=False):
    pradzia = 1
    if vizualizuoti:
        vizualizuoti_grafa(G)

    # Backtracking Algoritmas
    pradzios_laikas = time.time()
    ciklas_backtracking = hamiltono_ciklas_backtracking(G, pradzia)
    pabaigos_laikas = time.time()
    laikas_backtracking = (pabaigos_laikas - pradzios_laikas) * 1000
    backtracking_found = ciklas_backtracking is not None
    if vizualizuoti:
        spausdinti_laika("Backtracking", ciklas_backtracking, pabaigos_laikas, pradzios_laikas)

    # Tikimybinis Algoritmas
    pradzios_laikas = time.time()
    ciklas_tikimybinis = hamiltono_ciklas_tikimybinis(G, pradzia, bandymu_skaicius=1)
    pabaigos_laikas = time.time()
    laikas_tikimybinis = (pabaigos_laikas - pradzios_laikas) * 1000
    probabilistic_found = ciklas_tikimybinis is not None
    if vizualizuoti:
        spausdinti_laika("Tikimybinis", ciklas_tikimybinis, pabaigos_laikas, pradzios_laikas)

    return laikas_backtracking, laikas_tikimybinis, backtracking_found, probabilistic_found


def eksperimentas(dydis, bandymu_skaicius):
    logging.info(f"Starting experiment for graph size {dydis} with {bandymu_skaicius} trials.")
    bendra_backtracking_trukme = 0
    bendra_tikimybinis_trukme = 0
    bendra_briaunu_skaicius = 0
    backtracking_successes = 0
    probabilistic_successes = 0

    for i in range(bandymu_skaicius):
        m = (dydis * (dydis - 1)) // 2
        briaunos = generuoti_atsitiktines_briaunas(dydis, m)
        G = sukurti_grafa(dydis, briaunos)
        laikas_backtracking, laikas_tikimybinis, backtracking_found, probabilistic_found = palyginti_algoritmus(G)

        bendra_backtracking_trukme += laikas_backtracking
        bendra_tikimybinis_trukme += laikas_tikimybinis
        bendra_briaunu_skaicius += m
        backtracking_successes += backtracking_found
        probabilistic_successes += probabilistic_found
        logging.info(f"Trial {i + 1}/{bandymu_skaicius} for graph size {dydis} completed.")

    vidutine_backtracking_trukme = bendra_backtracking_trukme / bandymu_skaicius
    vidutine_tikimybinis_trukme = bendra_tikimybinis_trukme / bandymu_skaicius
    vidutinis_briaunu_skaicius = bendra_briaunu_skaicius / bandymu_skaicius
    backtracking_accuracy = backtracking_successes / bandymu_skaicius
    probabilistic_accuracy = probabilistic_successes / bandymu_skaicius

    logging.info(f"Experiment for graph size {dydis} completed.")
    return dydis, vidutine_backtracking_trukme, vidutine_tikimybinis_trukme, vidutinis_briaunu_skaicius, backtracking_accuracy, probabilistic_accuracy


def atlikti_eksperimentus(grafo_dydis, bandymu_skaicius):
    dydziai = []
    dydis = 6
    while dydis <= grafo_dydis:
        dydziai.append(dydis)
        dydis *= 2

    dydziai.append(grafo_dydis)

    with multiprocessing.Pool(processes=multiprocessing.cpu_count()) as pool:
        rezultatai = pool.starmap(eksperimentas, [(d, bandymu_skaicius) for d in dydziai])

    df = pd.DataFrame(rezultatai, columns=[
        'Grafo dydis',
        'Backtracking vidut. trukmė (ms)',
        'Tikimybinis vidut. trukmė (ms)',
        'Briaunų sk.',
        'Backtracking tikslumas',
        'Tikimybinis tikslumas'
    ])
    df['Briaunų sk.'] = df['Briaunų sk.'].map('{:g}'.format)

    print(df.to_string())
    vizualizuoti_grafo_trukme(df)
    vizualizuoti_tiksluma(df)


def spausdinti_laika(pavadinimas, ciklas, pabaigos_laikas, pradzios_laikas):
    print(f"{pavadinimas} Algoritmas Laikas: {(pabaigos_laikas - pradzios_laikas) * 1000:.3f} ms")
    if ciklas:
        print(f"Hamiltono Ciklas: {ciklas}")
    else:
        print("Hamiltono Ciklas nerastas")


def palyginti_algoritmu_tiksluma(dydis, bandymu_skaicius):
    rezultatai = []
    n = 3
    while n <= dydis:
        bendra_backtracking_tikslumas = 0
        bendra_tikimybinis_tikslumas = 0

        for _ in range(bandymu_skaicius):
            m = (n * (n - 1)) // 2
            briaunos = generuoti_atsitiktines_briaunas(n, m)
            G = sukurti_grafa(n, briaunos)

            _, _, backtracking_found, probabilistic_found = palyginti_algoritmus(G)
            bendra_backtracking_tikslumas += backtracking_found
            bendra_tikimybinis_tikslumas += probabilistic_found

        vidutinis_backtracking_tikslumas = bendra_backtracking_tikslumas / bandymu_skaicius
        vidutinis_tikimybinis_tikslumas = bendra_tikimybinis_tikslumas / bandymu_skaicius
        rezultatai.append((n, vidutinis_backtracking_tikslumas, vidutinis_tikimybinis_tikslumas))

        print(f"Grafo dydis: {n}, "
              f"Backtracking tikslumas: {vidutinis_backtracking_tikslumas:.2f}, "
              f"Tikimybinis tikslumas: {vidutinis_tikimybinis_tikslumas:.2f}")
        n += 1

    df = pd.DataFrame(rezultatai, columns=[
        'Grafo dydis',
        'Backtracking tikslumas',
        'Tikimybinis tikslumas'
    ])
    print(df.to_string())
    vizualizuoti_tiksluma(df)


def run_menu():
    while True:
        print("Pasirinkite veiksmą:")
        print("1. Skaityti grafą iš failo (matrica)")
        print("2. Generuoti atsitiktinį grafą")
        print("3. Eksperimentai")
        print("4. Tikslumas")
        print("0. Išeiti")

        choice = input("Įveskite pasirinkimo numerį: ")

        if choice == '1':
            grafas_dir = 'graphs'
            files = [f for f in os.listdir(grafas_dir) if f.endswith('.txt')]
            print("Galimi failai:")
            for i, file in enumerate(files):
                print(f"{i + 1}. {file}")
            file_choice = int(input("Pasirinkite failo numerį: ")) - 1
            failo_pavadinimas = os.path.join(grafas_dir, files[file_choice])
            G = skaityti_matrica_is_failo(failo_pavadinimas)
            palyginti_algoritmus(G, vizualizuoti=True)
        elif choice == '2':
            n = int(input("Įveskite grafo dydį (n): "))
            briaunas = generuoti_atsitiktines_briaunas(n, (n * (n - 1)) // 2)
            G = sukurti_grafa(n, briaunas)
            palyginti_algoritmus(G, vizualizuoti=True)
        elif choice == '3':
            n = int(input("Įveskite maksimalų grafo dydį eksperimentams: "))
            bandymu_skaicius = int(input("Įveskite bandymų skaičių eksperimentams: "))
            atlikti_eksperimentus(n, bandymu_skaicius)
        elif choice == '4':
            n = int(input("Įveskite grafo dydį: "))
            bandymu_skaicius = int(input("Įveskite bandymų skaičių: "))
            palyginti_algoritmu_tiksluma(n, bandymu_skaicius)
        elif choice == '0':
            break
        else:
            print("Neteisingas pasirinkimas. Bandykite dar kartą.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description='Hamiltono Ciklo Algoritmai')
    parser.add_argument('--graph_size', type=int, help='Maksimalus grafo dydis eksperimentams')
    parser.add_argument('--trials', type=int, help='Bandymų skaičius eksperimentams')
    parser.add_argument('--file', type=str, help='Failo pavadinimas su matrica')
    parser.add_argument('--accuracy', action='store_true', help='Palyginti algoritmų tikslumą')

    args = parser.parse_args()

    if args.graph_size:
        if args.accuracy:
            palyginti_algoritmu_tiksluma(args.graph_size, args.trials if args.trials else 10000)
        else:
            atlikti_eksperimentus(args.graph_size, args.trials if args.trials else 10000)
    elif args.file:
        G = skaityti_matrica_is_failo(args.file)
        palyginti_algoritmus(G, vizualizuoti=True)
    else:
        run_menu()
