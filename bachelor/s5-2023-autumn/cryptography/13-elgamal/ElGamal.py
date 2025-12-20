# use https://sagecell.sagemath.org/
"""
Variant 15:
Alice's public key: [p, g, beta]
Message m1 = 'the girl seemed entirely at ease', Signature: [gamma, delta_1]
Message m2 = 'the sweep of the glittering axe', Signature: [gamma, delta_2]
Cipher: [C_1, C_2]
"""

# Alphabet with space at the end
A = "abcdefghijklmnopqrstuvwxyz "


def i_skaiciu(text):
    t = ""
    for r in text:
        if r in A:
            ind = A.index(r) + 1
            if ind < 10:
                t = t + "0" + str(ind)
            else:
                t = t + str(ind)
    return int(t, 10)


def i_teksta(M):
    n = M
    text = ""
    while n > 0:
        ind = n % 100
        ind = ind - 1
        if (ind >= 0) & (ind < len(A)):
            text += A[ind]
            n = (n - ind + 1) // 100
        else:
            text += "?"
            n = (n - ind + 1) // 100
    return text[::-1]


# Variant 15 values
M_1 = i_skaiciu("the girl seemed entirely at ease")
M_2 = i_skaiciu("the sweep of the glittering axe")

p = 9239578947457680131331579655263729574293874452220909028800922963992243
g = 2
beta = 8178109344811039559544804939603034444441686830851889725480552908368432

gamma = 5528640075256979189609947700521347005375951245573930437074901375713154
delta_1 = 1058991524736998066768367931740967151206299040166360052665848904665243
delta_2 = 2168119378427727475955724890543318953740705809246093311510676344679157

C_1 = 6546446381548438538746322606607861211434981144276227903602966788676380
C_2 = 8294982951124759465072288771950787017366435416666613059682372388320381

# ============ PART 1: Verify signatures ============
print("=" * 60)
print("PART 1: Signature Verification")
print("=" * 60)
sig1_valid = power_mod(beta, gamma, p) * power_mod(gamma, delta_1, p) % p == power_mod(
    g, M_1, p
)
sig2_valid = power_mod(beta, gamma, p) * power_mod(gamma, delta_2, p) % p == power_mod(
    g, M_2, p
)
print(f"Signature 1 valid: {sig1_valid}")
print(f"Signature 2 valid: {sig2_valid}")

# ============ PART 2: Find private key ============
print("\n" + "=" * 60)
print("PART 2: Find Alice's Private Key")
print("=" * 60)

# Same gamma means same k was used
# k * (delta_1 - delta_2) = (m1 - m2) mod (p-1)
gcdNum = gcd(delta_1 - delta_2, p - 1)
print(f"gcd(delta_1 - delta_2, p-1) = {gcdNum}")

k_0 = ((M_1 - M_2) / (delta_1 - delta_2)) % ((p - 1) / gcdNum)
k_1 = k_0 + (p - 1) / gcdNum

# Check which k is correct
if power_mod(g, k_0, p) == gamma:
    k = k_0
    print(f"k_0 is correct")
else:
    k = k_1
    print(f"k_1 is correct")

print(f"k = {k}")

# Find private key: a * gamma = m1 - k*delta_1 mod (p-1)
# Need to solve: a * gamma ≡ (m1 - k*delta_1) mod (p-1)
rhs = (M_1 - k * delta_1) % (p - 1)
gcd_gamma = gcd(gamma, p - 1)
print(f"gcd(gamma, p-1) = {gcd_gamma}")

# Solve congruence: a * gamma ≡ rhs mod (p-1)
# This has solutions if gcd_gamma divides rhs
if rhs % gcd_gamma == 0:
    # Reduce the equation
    gamma_reduced = gamma // gcd_gamma
    rhs_reduced = rhs // gcd_gamma
    mod_reduced = (p - 1) // gcd_gamma

    # Now solve: a * gamma_reduced ≡ rhs_reduced mod mod_reduced
    a_base = (rhs_reduced * inverse_mod(gamma_reduced, mod_reduced)) % mod_reduced

    # Try all possible solutions: a = a_base + i * mod_reduced for i in 0..gcd_gamma-1
    for i in range(gcd_gamma):
        a_candidate = a_base + i * mod_reduced
        if power_mod(g, a_candidate, p) == beta:
            a = a_candidate
            print(f"\nPrivate key a = {a}")
            print(f"Verification g^a mod p == beta: True")
            break
else:
    print("No solution exists")

# ============ PART 3: Decrypt cipher ============
print("\n" + "=" * 60)
print("PART 3: Decrypt the cipher")
print("=" * 60)

# M = C_2 * C_1^(-a) mod p = C_2 * C_1^(p-1-a) mod p
decrypted_num = (C_2 * power_mod(C_1, p - 1 - a, p)) % p
decrypted_text = i_teksta(decrypted_num)

print(f"Decrypted number: {decrypted_num}")
print(f"Decrypted text: '{decrypted_text}'")

# ============ PART 4: DSA signature ============
print("\n" + "=" * 60)
print("PART 4: DSA Digital Signature")
print("=" * 60)

# Find greatest prime divisor of p-1
factors = factor(p - 1)
print(f"Factors of p-1: {factors}")

q = max([f[0] for f in factors])
print(f"Greatest prime divisor q = {q}")

# alpha = g^((p-1)/q) mod p
alpha = power_mod(g, (p - 1) // q, p)
print(f"alpha = {alpha}")

# DSA public key: beta_dsa = alpha^a mod p
beta_dsa = power_mod(alpha, a, p)

print(f"\nDSA Public Key:")
print(f"  p = {p}")
print(f"  q = {q}")
print(f"  alpha = {alpha}")
print(f"  beta = {beta_dsa}")

# Sign the decrypted message
M_decrypt = i_skaiciu(decrypted_text)
print(f"\nMessage to sign: '{decrypted_text}'")
print(f"Message as number: {M_decrypt}")

# Random k for DSA
k_dsa = randint(2, q - 1)
while gcd(k_dsa, q) != 1:
    k_dsa = randint(2, q - 1)
print(f"k_dsa = {k_dsa}")

# DSA signature: r = (alpha^k mod p) mod q, s = k^(-1) * (m + a*r) mod q
r = power_mod(alpha, k_dsa, p) % q
s = (inverse_mod(k_dsa, q) * (M_decrypt + a * r)) % q

print(f"\nDSA Signature:")
print(f"  r = {r}")
print(f"  s = {s}")

# Verify DSA signature
w = inverse_mod(s, q)
u1 = (M_decrypt * w) % q
u2 = (r * w) % q
v = (power_mod(alpha, u1, p) * power_mod(beta_dsa, u2, p) % p) % q
print(f"\nDSA Signature valid: {v == r}")
