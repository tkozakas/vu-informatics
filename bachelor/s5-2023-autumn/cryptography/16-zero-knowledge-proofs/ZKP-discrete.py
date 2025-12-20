import hashlib
from sage.all import *

"""
2. Find the discrete logarithm log_gy and publish the non-interactive proof, that you know the solution.

[g,y,p]=[2, 73826, 100003]
"""
[g, y, p] = [2, 73826, 100003]

# Find x such that g^x = y mod p
x = discrete_log(mod(y, p), mod(g, p))
print(f"Discrete log x = {x}")
print(f"Verification: g^x mod p = {power_mod(g, x, p)} (should equal y = {y})")

# Random v for commitment
v = randint(2, p - 2)
t = power_mod(g, v, p)
print(f"v = {v}, t = {t}")

# Hash for challenge
hr = f"{g}{y}{p}".encode()
h = hashlib.md5()
h.update(hr)
c = int(h.hexdigest(), 16) % (p - 1)
r = (v - c * x) % (p - 1)

Ats = [y, p, [c, r]]
print(f"Answer: {Ats}")

# Verification
print(
    f"\nVerification: g^r * y^c mod p = {power_mod(g, r, p) * power_mod(y, c, p) % p} (should equal t = {t})"
)
