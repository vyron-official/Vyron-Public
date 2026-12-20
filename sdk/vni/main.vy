package vni

# Example binding. Build with sdk/vni/build.sh, then pass
#   --native-lib sdk/vni/native/hello.so
private native sig native_add(a: Int, b: Int) -> Int = "hello.add"

public sig add(a: Int, b: Int) -> Int { return native_add(a, b) }
