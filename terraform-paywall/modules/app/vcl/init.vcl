# Declare backends
# ----------------
# Define a map of backends which we can use in `vcl_recv`

table backend_map BACKEND {
  %{ for host in backends ~}
  "${host}": F_${replace(host, "/[.-]/", "_")},
  %{ endfor ~}
}
