/* New headers turn strtol into a name only glibc 2.38 has. Having it here lets the programs start
   on systems from 2022 on, such as Ubuntu 22.04 and Debian 12. scripts/wgpu-clang links it in. */
long strtol(const char *text, char **end, int base);
long __isoc23_strtol(const char *text, char **end, int base) { return strtol(text, end, base); }
