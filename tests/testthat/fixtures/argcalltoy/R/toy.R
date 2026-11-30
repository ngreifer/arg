# Each exported function raises a condition from arg through an internal
# helper reached in a different way. The condition should report the call to
# the exported function. arg is called with `arg::` and not declared in
# DESCRIPTION, so the package can be installed without arg installed.

.helper <- function(...) {
  arg::err("something is wrong")
}

direct <- function(x) .helper()

via_anon_lapply <- function(x) {
  lapply(1, function(i) .helper())
}

via_lapply <- function(x) {
  lapply(1, .helper)
}

via_do_call <- function(x) do.call(.helper, list())

via_handlers <- function(x) {
  withCallingHandlers(.helper(),
                      warning = function(w) invokeRestart("muffleWarning"))
}

# A closure returned by a function factory
.make_fun <- function() {
  function() .helper()
}

via_closure_helper <- function(x) {
  f <- .make_fun()
  f()
}

via_closure <- function(x) {
  f <- function() arg::err("something is wrong")
  f()
}

# A callback run by a function in stats
via_stats <- function(x) {
  f <- function(p) .helper()
  stats::optimize(f, c(0, 1))
}

# An exported function called by another one; the outermost is reported
via_nested <- function(x) direct(x)

check_via_lapply <- function(x) {
  lapply(1, function(i) arg::arg_number(x))
}

or_via_lapply <- function(x) {
  lapply(1, function(i) arg::arg_or(x, arg::arg_number, arg::arg_string))
}

when_via_lapply <- function(x) {
  lapply(1, function(i) arg::when_supplied(x, arg::arg_number))
}

wrn_via_lapply <- function(x) {
  lapply(1, function(i) arg::wrn("something is odd"))
  invisible(NULL)
}

msg_via_lapply <- function(x) {
  lapply(1, function(i) arg::msg("something to note"))
  invisible(NULL)
}

generic <- function(x, ...) UseMethod("generic")

generic.default <- function(x, ...) {
  lapply(1, function(i) .helper())
}

# A method for a generic from another package (base); the frame's call is the
# call to the generic, `summary(object)`
make_toy <- function() {
  structure(list(), class = "argcalltoy")
}

summary.argcalltoy <- function(object, ...) {
  lapply(1, function(i) .helper())
}

# An exported function created by a function factory in base
via_vectorize <- Vectorize(function(x) .helper())

# An internal check used in arg_or(); it is not visible from arg's namespace
.check_toy <- function(x, .arg, .call) {
  if (!inherits(x, "argcalltoy")) {
    arg::err("{.arg {(.arg)}} must be a toy")
  }
}

or_internal_check <- function(x) {
  arg::arg_or(x, .check_toy, arg::arg_null)
}
