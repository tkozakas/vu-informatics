"""
Secret Sharing Schemes:
1. Shamir's Secret Sharing (threshold t=3)
2. Asmuth-Bloom Secret Sharing (threshold t=3)
3. Share secret from Exercise 2 using Shamir (5 participants, threshold t=3)
"""

# Exercise 1: Shamir's Secret Sharing
print("=" * 60)
print("Exercise 1: Shamir's Secret Sharing (threshold t=3)")
print("=" * 60)

p1 = 963044219
x_vals = [714990732, 126392631, 747593494]
s_vals = [857149834, 161948730, 758253601]

R = PolynomialRing(GF(p1), "x")
poly1 = R.lagrange_polynomial(zip(x_vals, s_vals))
secret1 = poly1(0)

print(f"p = {p1}")
print(f"x values: {x_vals}")
print(f"s values: {s_vals}")
print(f"Revealed secret: {secret1}")


# Exercise 2: Asmuth-Bloom Secret Sharing
print("\n" + "=" * 60)
print("Exercise 2: Asmuth-Bloom Secret Sharing (threshold t=3)")
print("=" * 60)

p2 = 953581301
primes = [969993481, 1649115841, 3178428221]
shares2 = [136814606, 941170673, 2358273307]

secret_mod_M = CRT_list(shares2, primes)
secret2 = secret_mod_M % p2

print(f"p = {p2}")
print(f"Primes: {primes}")
print(f"Shares: {shares2}")
print(f"Revealed secret: {secret2}")


# Exercise 3: Share secret from Ex.2 using Shamir (n=5, t=3)
print("\n" + "=" * 60)
print("Exercise 3: Share secret from Ex.2 using Shamir (n=5, t=3)")
print("=" * 60)

n = 5
t = 3
p3 = next_prime(secret2 * 2)

R3 = PolynomialRing(GF(p3), "x")
x = R3.gen()

a0 = secret2
a1 = randint(1, p3 - 1)
a2 = randint(1, p3 - 1)
poly3 = a0 + a1 * x + a2 * x ^ 2

shares3 = [(i, poly3(i)) for i in range(1, n + 1)]

print(f"Secret to share: {secret2}")
print(f"Number of participants: {n}")
print(f"Threshold: {t}")
print(f"Prime modulus p: {p3}")
print(f"Polynomial: f(x) = {a0} + {a1}*x + {a2}*x^2")
print(f"\nShares (x_i, s_i):")
for x_i, s_i in shares3:
    print(f"  Participant {x_i}: ({x_i}, {s_i})")

# Verification
print("\nVerification (using first 3 shares):")
x_verify = [shares3[0][0], shares3[1][0], shares3[2][0]]
s_verify = [shares3[0][1], shares3[1][1], shares3[2][1]]
poly_verify = R3.lagrange_polynomial(zip(x_verify, s_verify))
recovered = poly_verify(0)
print(f"Recovered secret: {recovered}")
print(f"Matches original: {recovered == secret2}")
