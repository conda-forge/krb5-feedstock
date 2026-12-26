#include <krb5.h>

int main(void) {
  krb5_context context;
  if (krb5_init_context(&context)) return 1;
  krb5_free_context(context);
  return 0;
}
