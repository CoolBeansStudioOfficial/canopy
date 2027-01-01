# Security

Please report a vulnerability through "Report a vulnerability" on the Security tab of this repository, and not in an issue.

What to know when using Canopy:

- Rules are code that runs in the compiler and in your program. Only build rules that you trust, as with any package.
- The folder given as `cache` holds translated kernels. Whoever can write to it decides what the card runs, so nobody else should.
- Inputs may come from anywhere. One that makes a run read or write outside its tables is a vulnerability.
