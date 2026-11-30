#' Throw an Error, Warning, or Message
#'
#' These functions are similar to [stop()]/[cli::cli_abort()], [warning()]/[cli::cli_warn()], and [message()]/[cli::cli_inform()], throwing an error, warning, and message, respectively. Minor processing is done to capitalize the first letter of the message, add a period at the end (if it makes sense to), and add information about the calling function.
#'
#' @param m the message to be displayed, passed to the `message` argument of [rlang::abort()], [rlang::warn()], or [rlang::inform()].
#' @param .call the execution environment of a currently running function, e.g. `.call = rlang::current_env()`. The corresponding function call is retrieved and mentioned in error messages as the source of the error. See the `call` argument of [rlang::abort()] for details. Set to `NULL` to omit call information. The default is to search along the call stack for the first user-facing function in another package, if any.
#' @param .envir the environment to evaluate the glue expressions in. See [rlang::abort()] for details. Typically this does not need to be changed.
#' @param immediate whether to output the warning immediately (`TRUE`, the default) or save all warnings until the end of execution (`FALSE`). See [warning()] for details. Note that the default here differs from that of `warning()`.
#' @param \dots other arguments passed to [rlang::abort()], [rlang::warn()], or [rlang::inform()].
#'
#' @details
#' These functions are simple wrappers for the corresponding functions in \pkg{rlang}, namely [rlang::abort()] for `err()`, [rlang::warn()] for `wrn()`, and [rlang::inform()] for `msg()`, but which function almost identically to the \pkg{cli} versions. Their main differences are that they additionally process the input (capitalizing the first character of the message and adding a period to the end if needed, unless multiple strings are provided). `err()` is used inside all `arg_*()` functions in \pkg{arg}.
#'
#' @return
#' `err()` throws an error condition. `wrn()` throws a warning condition and invisibly returns the formatted warning message as a string. `msg()` signals a message and invisibly returns `NULL`.
#'
#' @seealso
#' * Base versions: [stop()], [warning()], [message()]
#' * \pkg{rlang} versions: [rlang::abort()], [rlang::warn()], [rlang::inform()]
#' * \pkg{cli} versions: [cli::cli_abort()], [cli::cli_warn()], [cli::cli_inform()]
#'
#' @examples
#' f <- function(x) {
#'   err("this is an error, and {.arg x} is {.type {x}}")
#' }
#'
#' try(f(1))
#'
#' g <- function(x) {
#'   wrn("this warning displayed last", immediate = FALSE)
#'   wrn("this warning displayed first")
#' }
#'
#' try(g(1))
#'
#' h <- function() {
#'   msg("is a period added at the end?")
#'   msg("not when the message ends in punctuation!")
#'   msg(c("or when multiple",
#'         "!" = "messages",
#'         "v" = "are",
#'         "*" = "displayed"))
#'   msg("otherwise yes")
#' }
#'
#' h()

#' @export
err <- function(m, .call, .envir = rlang::caller_env(), ...) {

  # Probe fast-path: arg_or()/arg_and() only need to know that this check failed,
  # not its (expensive to format) message, which they would discard. Forcing `m`
  # first preserves the behavior of a malformed `.msg` (whose validation raises an
  # internal_arg_error); the costly cli formatting below is what we skip.
  if (isTRUE(.arg_state$probe)) {
    force(m)
    stop(.arg_probe_cnd)
  }

  arg_env(.envir, .call = rlang::current_env()) |>
    internal_arg()

  if (rlang::is_missing(.call)) {
    .call <- .pkg_caller_call()
  }

  for (i in seq_along(m)) {
    m[i] <- cli::format_inline(m[i], .envir = .envir)
  }

  m[] <- .tidy_msg(m) |>
    cli::ansi_simplify()

  rlang::abort(m, call = .call, use_cli_format = TRUE,
               .frame = .envir, ...)
}

#' @export
#' @rdname err
wrn <- function(m, immediate = TRUE, .call, .envir = rlang::caller_env(), ...) {
  arg_flag(immediate, .call = rlang::current_env()) |>
    internal_arg()
  arg_env(.envir, .call = rlang::current_env()) |>
    internal_arg()

  if (rlang::is_missing(.call)) {
    .call <- .pkg_caller_call()
  }

  if (isTRUE(immediate) && isTRUE(all.equal(0, getOption("warn")))) {
    rlang::local_options(warn = 1)
  }

  for (i in seq_along(m)) {
    m[i] <- cli::format_inline(m[i], .envir = .envir)
  }

  m[] <- .tidy_msg(m) |>
    cli::ansi_simplify()

  cli::format_warning(m, .envir = .envir) |>
    rlang::warn(call = .call, ...)
}

#' @export
#' @rdname err
msg <- function(m, .call, .envir = rlang::caller_env(), ...) {
  arg_env(.envir, .call = rlang::current_env()) |>
    internal_arg()

  if (rlang::is_missing(.call)) {
    .call <- .pkg_caller_call()
  }

  for (i in seq_along(m)) {
    m[i] <- cli::format_inline(m[i], .envir = .envir)
  }

  m[] <- .tidy_msg(m) |>
    cli::ansi_simplify()

  cli::format_message(m, .envir = .envir) |>
    rlang::inform(call = .call, ...)
}

# Capitalize first character (if letter), add period at the end
# (if no other ending punctuation)
.tidy_msg <- function(m) {
  if (!is_scalar(m) || !nzchar(m)) {
    return(m)
  }

  # Capitalize first letter
  m[] <- ansi_upper_first(m)

  # Add period to end
  if (!cli::ansi_grepl("([.]|[?]|[!])$", m)) {
    m[] <- paste0(m, ".")
  }

  m
}

# Find the call to the user-facing function of the package that called arg, so
# conditions are reported as coming from it. Each frame is labeled with the
# namespace its function was defined in; topenv() is used so that anonymous
# functions and closures returned by function factories are labeled with their
# package. Walking outward from arg's own frames, the first package frame starts
# a block that continues through frames of that package, arg, and base packages
# (so internal code reached through lapply(), do.call(), tryCatch(), etc. stays
# in the block). The outermost frame in the block whose function is exported or
# a registered S3 method is returned, or NULL if there is none; a method reached
# by S3 dispatch is reported as a call to its generic.
.pkg_caller_call <- function() {
  nf <- sys.nframe()

  arg <- utils::packageName()

  .pkg_names <- character(nf)

  # Get package names for all calls in the stack
  for (i in seq_len(nf)) {
    fn <- sys.function(i)

    if (!is.function(fn) || is.primitive(fn)) {
      next
    }

    .pkg_names[i] <- environment(fn) |>
      topenv() |>
      environmentName()
  }

  .pkg_transparent <- c("", arg, "rlang", "base", "stats", "utils", "methods")

  arg_passed <- FALSE
  pkg_name <- NULL
  pkg_funs <- NULL
  out_ind <- NULL

  for (i in seq(nf, 1L)) {
    if (!arg_passed) {
      if (.pkg_names[i] == arg) {
        arg_passed <- TRUE
      }

      next
    }

    n <- rlang::call_name(sys.call(i))

    if (.pkg_names[i] %in% .pkg_transparent) {
      # An exported function created by a function factory in base (e.g.,
      # Vectorize()) is labeled with base; it is recognized by being identical
      # to the exported function
      if (is_not_null(pkg_name) && is_not_null(n) && n %in% pkg_funs &&
          identical(sys.function(i),
                    get0(n, envir = asNamespace(pkg_name), inherits = FALSE))) {
        out_ind <- i
      }

      next
    }

    if (is_null(pkg_name)) {
      pkg_name <- .pkg_names[i]

      # Functions defined in the global environment (user code) or anywhere
      # else outside a loaded namespace end the search
      if (!isNamespaceLoaded(pkg_name)) {
        return(NULL)
      }

      pkg_funs <- c(getNamespaceExports(pkg_name),
                    .getNamespaceInfo(asNamespace(pkg_name), "S3methods")[, 3L])
    }
    else if (.pkg_names[i] != pkg_name) {
      break
    }

    if (is_not_null(n) && n %in% pkg_funs) {
      out_ind <- i
    }
  }

  if (is_null(out_ind)) {
    return(NULL)
  }

  out <- sys.call(out_ind)

  # R records the call to a method reached by S3 dispatch with the method's
  # name (e.g., `summary.foo(object)`); it is reported as a call to the generic,
  # as the user wrote it. A method called directly has no `.Generic`.
  generic <- get0(".Generic", envir = sys.frame(out_ind), inherits = FALSE)

  if (rlang::is_string(generic)) {
    out[[1L]] <- as.name(generic)
  }

  out
}
