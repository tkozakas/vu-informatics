import hashlib
from sage.all import *

"""
1. Solve the congruence x^2=c mod p and publish the non-interactive proof, that you know the solution.
 
 [c,p]=[90321, 100003]
"""
[c, p] = [90321, 100003]

# p = 4k + 3
k = (p - 3) // 4
u = power_mod(c, k + 1, p)
print(f"Solution u = {u}")
print(f"Verification: u^2 mod p = {power_mod(u, 2, p)} (should equal c = {c})")

# Generate random r_i values
r_i = []
while len(r_i) < 5:
    randomNum = randint(2, p - 1)
    if gcd(randomNum, p) == 1:
        r_i.append(randomNum)

print(f"r_i = {r_i}")

C = [c * power_mod(t, -2, p) % p for t in r_i]
U = [u * t % p for t in r_i]
print("C = ", C)

# Hash C values concatenated
hr = "".join(str(ci) for ci in C).encode()
h = hashlib.md5()
h.update(hr)
h_value = h.hexdigest()
bt = bin(int(h_value[-2:], 16))[-5:]
print(f"Hash bits: {bt}")

# Build proof based on hash bits
proof_values = []
for i, bit in enumerate(bt):
    if bit == "0":
        proof_values.append(r_i[i])
    else:
        proof_values.append(U[i])

Proof = [C, proof_values]
ats = [c, p, Proof]
print(f"Answer: {ats}")
