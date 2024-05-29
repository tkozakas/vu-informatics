import random


def hamiltono_ciklas_tikimybinis(G, pradzia, bandymu_skaicius=1):
    def rasti_cikla(G, pradzia):
        G_kopija = G.copy()
        ndp = pradzia
        kelias = []

        while True:
            if len(list(G_kopija.neighbors(ndp))) == 0:
                return None  # Jei nebera kaimynu
            else:
                v = random.choice(list(G_kopija.neighbors(ndp)))  # Pasirenkamas atsitiktinis kaimynas
                G_kopija.remove_edge(ndp, v)
                if v != pradzia and v not in [x[0] for x in kelias]:  # Jei kelias neįtrauktas į kelio sąrašą
                    kelias.append((ndp, v))
                    ndp = v
                elif v != pradzia and v in [x[0] for x in kelias]:  # Jei kelias įtrauktas į kelio sąrašą
                    u = next(u for u, v2 in kelias if v2 == v)  # Randamas kelias iki pasirinkto kaimyno
                    kelias.remove((u, v))
                    kelias.append((ndp, v))
                    ndp = u

            if len(kelias) == len(G.nodes) - 1 and pradzia in G.neighbors(ndp):
                break  # Jei visi viršūnės yra kelyje ir pradinė viršūnė yra kaimynas paskutinei viršūnei

        kelias.append((ndp, pradzia))
        return [pradzia] + [v for u, v in kelias]

    for _ in range(bandymu_skaicius):
        result = rasti_cikla(G, pradzia)
        if result is not None:
            return result
    return None
