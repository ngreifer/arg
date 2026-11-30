#' Check Arguments When Supplied
#'
#' These functions check arguments only when they are supplied (`when_supplied()`) or when not `NULL` (`when_not_null()`). Multiple checks can be applied in sequence. This allows arguments not to have to be supplied, but checks them only if they are.
#'
#' @inheritParams arg_is
#' @param \dots `arg_*()` functions or unevaluated function calls to be applied to `x`. See Examples.
#'
#' @details
#' An error will be thrown only if `x` is supplied and fails one of the supplied checks (`when_supplied()`) or is not `NULL` and fails one of the supplied checks (`when_not_null()`).
#'
#' The `...` arguments can be passed either as functions, e.g.,
#' ```
#' when_supplied(x,
#'               arg_number,
#'               arg_gt)
#' ```
#' or as unevaluated function calls with the `x` argument absent, e.g.,
#' ```
#' when_supplied(x,
#'               arg_number(),
#'               arg_gt(bound = 0))
#' ```
#' or as a mixture of both.
#'
#' `when_supplied()` only makes sense to use for an argument that has no default value but which can be omitted. `when_not_null()` makes sense to use for an argument with a default value of `NULL`.
#'
#' @inherit arg_is return
#'
#' @seealso [arg_or()], [arg_supplied()]
#'
#' @examples
#' f <- function(z) {
#'   when_supplied(z,
#'                 arg_number,
#'                 arg_between(c(0, 1)))
#' }
#'
#' try(f())    # No error: not supplied
#' try(f("a")) # Error: not a number
#' try(f(2))   # Error: not within 0-1 range
#' try(f(.7))  # No error: number within range
#'
#' g <- function(z = NULL) {
#'   when_not_null(z,
#'                 arg_number,
#'                 arg_between(c(0, 1)))
#' }
#'
#' try(g())     # No error: NULL okay
#' try(g(NULL)) # No error: NULL okay
#' try(g("a"))  # Error: not a number
#' try(g(2))    # Error: not within 0-1 range
#' try(g(.7))   # No error: number within range

#' @export
when_supplied <- function(x, ..., .arg = rlang::caller_arg(x), .call) {
  if (!rlang::is_missing(x)) {
    force(.arg)
    arg_dots_supplied(..., .call = rlang::current_env()) |>
      internal_arg()

    dots <- rlang::call_match(dots_expand = FALSE)[["..."]]
    x_name <- rlang::caller_arg(x)

    # The checks are evaluated, and their functions found, where they were written
    env <- rlang::caller_env()

    for (i in seq_along(dots)) {
      cnd <- .to_arg_fun_call(dots[[i]], x_name, .arg, env) |>
        eval(env) |>
        rlang::catch_cnd(classes = "error")

      if (rlang::cnd_inherits(cnd, "internal_arg_error")) {
        err("", .call = rlang::current_env(), parent = cnd)
      }

      if (inherits(cnd, "error")) {
        prefix <- cli::format_inline("When {.arg {(.arg)}} is supplied,")
        .emit_when_error(cnd, prefix, .arg, .call, environment())
      }
    }
  }
}

#' @export
#' @rdname when_supplied
when_not_null <- function(x, ..., .arg = rlang::caller_arg(x), .call) {
  if (is_not_null(x)) {
    force(.arg)
    arg_dots_supplied(..., .call = rlang::current_env()) |>
      internal_arg()

    dots <- rlang::call_match(dots_expand = FALSE)[["..."]]
    x_name <- rlang::caller_arg(x)

    # The checks are evaluated, and their functions found, where they were written
    env <- rlang::caller_env()

    for (i in seq_along(dots)) {
      cnd <- .to_arg_fun_call(dots[[i]], x_name, .arg, env) |>
        eval(env) |>
        rlang::catch_cnd(classes = "error")

      if (rlang::cnd_inherits(cnd, "internal_arg_error")) {
        err("", .call = rlang::current_env(), parent = cnd)
      }

      if (inherits(cnd, "error")) {
        prefix <- cli::format_inline("When {.arg {(.arg)}} is not {.val {list(NULL)}},")
        .emit_when_error(cnd, prefix, .arg, .call, environment())
      }
    }
  }
}

# Re-raise a caught check error, prefixing its first line (e.g. "When `x` is
# supplied, ..."). A single-line message goes through err() (capitalize + add a
# period); a multi-line cascade (from a nested arg_and()/arg_or()) is emitted
# verbatim with use_cli_format = FALSE so its indentation is preserved.
.emit_when_error <- function(cnd, prefix, .arg, .call, .frame) {
  if (rlang::is_missing(.call)) {
    .call <- .pkg_caller_call()
  }

  node <- cnd[["arg_node"]]

  lines <- if (is_not_null(node)) {
    # Re-render the cascade with the prefix joined to its header before wrapping,
    # rather than pasting it onto a line that has already been wrapped without it.
    render_block(node, .arg, width = .cnd_width(), prefix = prefix)
  }
  else {
    msg <- conditionMessage(cnd) |>
      cli::ansi_strsplit("\n") |>
      unlist(recursive = FALSE)

    msg[1L] <- paste(prefix, ansi_lower_first(msg[1L]))
    msg
  }

  if (is_scalar(lines)) {
    err(lines, .call = .call, .envir = .frame)
  }

  paste(lines, collapse = "\n") |>
    cli::ansi_simplify() |>
    rlang::abort(call = .call, use_cli_format = FALSE,
                 .frame = .frame)
}

.to_arg_fun_call <- function(arg_call, x_name, .arg, env) {
  if (!is.call(arg_call) ||
      any_apply(as.list(arg_call), identical, as.name("::")) ||
      any_apply(as.list(arg_call), identical, as.name(":::"))) {
    arg_call <- rlang::call2(arg_call)
  }

  call_fun <- eval(arg_call[[1L]], env)

  fmls <- rlang::fn_fmls_names(call_fun)

  if ("x" %in% fmls && !("x" %in% names(arg_call))) {
    arg_call <- rlang::call_modify(arg_call, !!!list(x = str2lang(x_name)))
  }

  if (".arg" %in% fmls) {
    arg_call <- rlang::call_modify(arg_call, !!!list(.arg = .arg))
  }

  if (".call" %in% fmls) {
    arg_call <- rlang::call_modify(arg_call, !!!list(.call = NULL))
  }

  rlang::call_match(call = arg_call, fn = call_fun)
}
