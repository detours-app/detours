// Swift's static libraries reference both functions. Jammy defaults to the
// glibc 2.35 symbols, while Rocky Linux 9 provides the original x86_64 ABI.
extern double compatible_hypot(double, double);
extern float compatible_hypotf(float, float);
__asm__(".symver compatible_hypot,hypot@GLIBC_2.2.5");
__asm__(".symver compatible_hypotf,hypotf@GLIBC_2.2.5");

double __wrap_hypot(double x, double y) {
    return compatible_hypot(x, y);
}

float __wrap_hypotf(float x, float y) {
    return compatible_hypotf(x, y);
}
