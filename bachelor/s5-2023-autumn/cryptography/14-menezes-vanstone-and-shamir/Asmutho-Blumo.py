# use https://sagecell.sagemath.org/
"""
Variant 78:
1. Menezes-Vanstone Decryption on Elliptic Curve
2. ElGamal Digital Signature on Elliptic Curve
"""

# ============ PART 1: Menezes-Vanstone Decryption ============
print("=" * 60)
print("PART 1: Menezes-Vanstone Decryption")
print("=" * 60)

# Parameters for variant 78
r = 353  # private key
E = EllipticCurve(GF(3001), [-7, 2])
P = E([21, 2819])
p = 509  # order of point P

# Cipher
C = [
    [[359, 2603], 249, 285],
    [[1590, 883], 244, 302],
    [[1453, 480], 38, 14],
    [[2, 2706], 229, 113],
    [[1852, 432], 207, 108],
    [[163, 2023], 78, 96],
    [[2656, 1871], 88, 506],
]

answer = ""

for C_0, C_1, C_2 in C:
    out = E(C_0) * r  # shared secret point
    [x, y] = [int(out[0]), int(out[1])]
    # Decrypt: m1 = C_1 / x mod p, m2 = C_2 / y mod p
    Md = [(C_1 / x) % p, (C_2 / y) % p]
    print(
        f"C_0={C_0}, out=({x},{y}), C_1={C_1}, C_2={C_2} -> m1={int(Md[0])}, m2={int(Md[1])} -> '{chr(int(Md[0]))}{chr(int(Md[1]))}'"
    )
    answer += chr(int(Md[0]))
    answer += chr(int(Md[1]))

print(f"\nDecrypted text: '{answer}'")

# ============ PART 2: ElGamal Signature ============
print("\n" + "=" * 60)
print("PART 2: ElGamal Digital Signature")
print("=" * 60)


def f(t):
    return int(t[0])  # f(E[x,y]) = x


M = 100  # message to sign
N = P.order()  # N = 509
print(f"Message m = {M}")
print(f"Order of P: N = {N}")

# Choose k coprime with N
k = 23  # gcd(23, 509) = 1 since 509 is prime
while gcd(k, N) != 1:
    k += 1

R = k * P
print(f"\nk = {k}")
print(f"R = k*P = {R}")
print(f"f(R) = {f(R)}")

# Signature: s = (m - r * f(R)) / k mod N
s = (int(M - r * f(R)) / k) % N

# Public key: Y = r * P
Y = r * P

print(f"\nElGamal Public Key:")
print(f"  E = EllipticCurve(GF(3001), [-7, 2])")
print(f"  P = {P}")
print(f"  N (order of P) = {N}")
print(f"  Y = r*P = {Y}")

print(f"\nElGamal Signature:")
print(f"  R = {R}")
print(f"  s = {int(s)}")

# Verification
print("\nVerification:")
K_v = r * P  # public key
Rd = R
sd = s
V1 = f(Rd) * K_v + int(sd) * Rd
V2 = M * P
print(f"f(R)*Y + s*R = {V1}")
print(f"m*P = {V2}")
print(f"Signature valid: {V1 == V2}")
