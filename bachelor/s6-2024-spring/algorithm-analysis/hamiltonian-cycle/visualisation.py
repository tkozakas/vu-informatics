import matplotlib.pyplot as plt
import networkx as nx


def sukurti_grafa(n, briaunos):
    G = nx.Graph()
    G.add_nodes_from(range(1, n))
    G.add_edges_from(briaunos)
    return G


def vizualizuoti_tiksluma(df):
    plt.figure(figsize=(10, 6))
    plt.plot(df['Grafo dydis'], df['Backtracking tikslumas'], label='Backtracking tikslumas', marker='o')
    plt.plot(df['Grafo dydis'], df['Tikimybinis tikslumas'], label='Tikimybinis tikslumas', marker='o')
    plt.xlabel('Grafo dydis')
    plt.ylabel('Tikslumas')
    plt.title('Algoritmų tikslumo palyginimas')
    plt.legend()
    plt.grid(True)
    plt.show()


def vizualizuoti_grafa(G):
    pos = nx.spring_layout(G)
    nx.draw(G, pos, with_labels=True, node_color='lightblue', edge_color='gray')
    plt.show()


def plot_algorithm_time(grafo_dydis, trukme, label, color, title, xlabel='Grafo dydis', ylabel='Vidut. trukmė (ms)'):
    plt.figure(figsize=(10, 6))
    plt.plot(grafo_dydis, trukme, label=label, color=color)
    plt.xlabel(xlabel)
    plt.ylabel(ylabel)
    plt.title(title)
    plt.legend()
    plt.grid(True)
    plt.show()


def vizualizuoti_backtracking_trukme(df):
    plot_algorithm_time(
        df['Grafo dydis'],
        df['Backtracking vidut. trukmė (ms)'],
        label='Backtracking vidut. trukmė (ms)',
        color='blue',
        title='Backtracking algoritmo vidutinės trukmės priklausomybė nuo grafo dydžio'
    )


def vizualizuoti_tikimybinis_trukme(df):
    plot_algorithm_time(
        df['Grafo dydis'],
        df['Tikimybinis vidut. trukmė (ms)'],
        label='Tikimybinis vidut. trukmė (ms)',
        color='green',
        title='Tikimybinis algoritmo vidutinės trukmės priklausomybė nuo grafo dydžio'
    )


def vizualizuoti_abu_algoritmus(df):
    plt.figure(figsize=(10, 6))
    plt.plot(df['Grafo dydis'], df['Backtracking vidut. trukmė (ms)'], label='Backtracking vidut. trukmė (ms)', color='blue')
    plt.plot(df['Grafo dydis'], df['Tikimybinis vidut. trukmė (ms)'], label='Tikimybinis vidut. trukmė (ms)', color='green')
    plt.xlabel('Grafo dydis')
    plt.ylabel('Vidut. trukmė (ms)')
    plt.title('Algoritmų vidutinės trukmės priklausomybė nuo grafo dydžio')
    plt.legend()
    plt.grid(True)
    plt.show()


def vizualizuoti_grafo_trukme(df):
    vizualizuoti_backtracking_trukme(df)
    vizualizuoti_tikimybinis_trukme(df)
    vizualizuoti_abu_algoritmus(df)
