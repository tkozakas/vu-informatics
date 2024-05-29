import sys


def hamiltono_ciklas_backtracking(G, pradzia):
    sys.setrecursionlimit(100000)
    n = len(G.nodes)
    kelias = [pradzia]

    def backtracking(v):
        if len(kelias) == n:  # Jei visos viršūnės yra kelyje
            return kelias[0] in G.neighbors(v)  # Tikrinama ar paskutinė viršūnė yra kaimynas pradinės viršūnės
        for kaimynas in G.neighbors(v):  # Einama per kaimynus
            if kaimynas not in kelias:  # Tikrinama ar kaimynas neįtrauktas į kelio sąrašą
                kelias.append(kaimynas)
                if backtracking(kaimynas):  # Rekursyviai ieškoma kelio
                    return True
                kelias.pop()  # Jei kelias neįtrauktas į kelio sąrašą, jis pašalinamas
        return False

    if backtracking(pradzia):
        return kelias
    else:
        return None
