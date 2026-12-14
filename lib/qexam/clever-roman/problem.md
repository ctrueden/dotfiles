Write a Python 3 program that writes "clever" roman numerals: for each target
number, the *shortest* string of roman numeral symbols that evaluates to it
under the rules below. These are not the traditional digit-by-digit numerals.

## Symbols

I = 1, V = 5, X = 10, L = 50, C = 100, D = 500, M = 1000

## Evaluation

Read the string left to right. Each symbol adds its value to the total, unless
it is immediately followed by a symbol of strictly larger value, in which case
it subtracts its value instead. Any smaller symbol may subtract from any larger
one: IM, XD, VX and LM are all allowed (IM = 999).

## Well-formedness rules

A numeral is valid only if all of these hold:

1. V, L and D may each appear at most once in the whole numeral, whether they
   add or subtract.
2. No symbol may appear more than 3 times consecutively. XXX is fine; XXXX is
   never allowed, not even as XXXXM.
3. No chained subtraction: if a symbol subtracts, the symbol right after it
   must add. IXM ("M - X - I") is not allowed.
4. Only the final (rightmost) occurrence of a value may be subtracted from. If
   a symbol is subtracted from, that same symbol must not appear anywhere later
   in the numeral. MXMIII is fine (only the second, final M is reduced), but
   XMM and IVMIM are not.

## Examples

- 1993 is traditionally MCMXCIII (8 symbols). The shortest valid numeral is
  MXMIII (6 symbols): 1000 - 10 + 1000 + 1 + 1 + 1 = 1993.
- 4 is IV, 9 is IX, and 999 is IM.
- 1000 is M and 2000 is MM.

## Task

Define a function `clever_roman(n: int) -> str` that returns a shortest valid
numeral for any 1 <= n <= 2000. When several valid numerals are equally short,
any one of them is correct. Your function will be checked against every n
from 1 to 2000, so correctness for all of them matters more than anything else.

Requirements:

- Use only the Python standard library.
- Calling `clever_roman(n)` for every n from 1 to 2000, one after another in a
  single process, must take less than 10 seconds in total.
- Do not read input or print output at import time; just define the function
  (and any helpers).

Reply with your complete solution as a single ```python code block. There is
no one to answer questions, so make reasonable decisions where needed.
