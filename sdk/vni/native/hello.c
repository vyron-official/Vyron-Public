/*
 * Copyright (c) 2026 Samuel Orji. All rights reserved.
 * Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
 * Copying, forking, modifying, redistributing or rebranding is prohibited.
 */

#include "vni/vyron_native.h"

VNI_MODULE_ABI()

static vni_status hello_add(vni_env *env, const vni_value *args,
                            uint32_t arg_count, vni_value *result) {
  int64_t a;
  int64_t b;

  if (env == NULL || result == NULL || (arg_count != 0 && args == NULL)) {
    return VNI_ERR_INVALID_ARGUMENT;
  }
  if (arg_count != 2) {
    return vni_fail(env, VNI_ERR_ARITY_MISMATCH,
                    "hello.add expects exactly two arguments");
  }
  if (args[0].kind != VNI_KIND_INT || args[1].kind != VNI_KIND_INT) {
    return vni_fail(env, VNI_ERR_TYPE_MISMATCH,
                    "hello.add expects two Int arguments");
  }

  a = args[0].as.integer;
  b = args[1].as.integer;
  if ((b > 0 && a > INT64_MAX - b) ||
      (b < 0 && a < INT64_MIN - b)) {
    return vni_fail(env, VNI_ERR_INVALID_ARGUMENT,
                    "hello.add integer overflow");
  }

  *result = vni_make_int(a + b);
  return VNI_OK;
}

VNI_EXPORT vni_status vyron_native_init(const vni_host_api *host,
                                        vni_registrar *registrar) {
  if (host == NULL || registrar == NULL ||
      host->abi_version != VNI_ABI_VERSION ||
      host->register_function == NULL) {
    return VNI_ERR_ABI_MISMATCH;
  }
  return host->register_function(registrar, "add", hello_add, 2);
}
