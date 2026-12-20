# Exception module compatibility note

The canonical `exception` implementation is maintained at
`modules/builtins/exception/exception.vy`. The former duplicate package source
was byte-identical and caused duplicate package declarations when the compiler
indexed both standard-library trees. Importers continue to use `exception`;
the builtin package is the single source of truth.
