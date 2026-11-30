# Changelog

## *arg* (development version)

- Fixed a bug in which errors, warnings, and messages from *arg* did not
  report the call to the user-facing function of the package that raised
  them when they were raised in internal code reached through a base
  function like [`lapply()`](https://rdrr.io/r/base/lapply.html) or
  [`do.call()`](https://rdrr.io/r/base/do.call.html), a closure, or an
  S3 method, or when the user-facing function was created by
  [`Vectorize()`](https://rdrr.io/r/base/Vectorize.html).

- Errors, warnings, and messages raised in an S3 method reached by
  dispatch now report the call to the generic (e.g.,
  [`summary()`](https://rdrr.io/r/base/summary.html)) rather than to the
  method (e.g., `summary.foo()`).

- Fixed a bug in
  [`arg_or()`](https://ngreifer.github.io/arg/reference/arg_or.md),
  [`arg_and()`](https://ngreifer.github.io/arg/reference/arg_or.md),
  [`when_supplied()`](https://ngreifer.github.io/arg/reference/when_supplied.md),
  and
  [`when_not_null()`](https://ngreifer.github.io/arg/reference/when_supplied.md)
  in which check functions were looked up from *arg*’s namespace rather
  than where the checks were written, so a check defined inside a
  function or internal to another package was reported as not found.

- Fixed a bug in
  [`arg_and()`](https://ngreifer.github.io/arg/reference/arg_or.md) in
  which a passing check whose arguments refer to variables in the
  calling function was described by an “object not found” error.

- Fixed a bug in
  [`arg_or()`](https://ngreifer.github.io/arg/reference/arg_or.md) and
  [`arg_and()`](https://ngreifer.github.io/arg/reference/arg_or.md) in
  which a warning or message raised while evaluating `x` or while
  running a check caused the check to pass. Warnings and messages are
  now shown once, and an error raised while evaluating `x` is raised as
  it is by a single check.

- [`arg_no_NA()`](https://ngreifer.github.io/arg/reference/arg_no_NA.md),
  [`arg_all_NA()`](https://ngreifer.github.io/arg/reference/arg_no_NA.md),
  and
  [`arg_unique()`](https://ngreifer.github.io/arg/reference/arg_unique.md)
  no longer throw an uninformative error or warning when `x` is not a
  vector (e.g., a function or a formula).
  [`arg_no_NA()`](https://ngreifer.github.io/arg/reference/arg_no_NA.md)
  also no longer says that a data frame with one column “must not be
  NA”.

- [`arg_colnamed()`](https://ngreifer.github.io/arg/reference/arg_named.md)
  no longer throws an uninformative error for 1-D arrays, such as
  one-way tables.

- [`arg_color()`](https://ngreifer.github.io/arg/reference/arg_color.md)
  and its variants now reject numbers outside the range of integers
  (e.g., `Inf`), which
  [`grDevices::col2rgb()`](https://rdrr.io/r/grDevices/col2rgb.html)
  converts to transparent with a warning.

## *arg* 0.2.1

CRAN release: 2026-07-30

- [`arg_or()`](https://ngreifer.github.io/arg/reference/arg_or.md) now
  runs much faster when some conditions fail and others pass.

- Fixed bug in nested
  [`arg_or()`](https://ngreifer.github.io/arg/reference/arg_or.md)/[`arg_and()`](https://ngreifer.github.io/arg/reference/arg_or.md)
  introduced in previous version. Such errors render much more cleanly.

- Nested errors are formatted more cleanly when used with
  [`when_not_null()`](https://ngreifer.github.io/arg/reference/when_supplied.md)
  and
  [`when_supplied()`](https://ngreifer.github.io/arg/reference/when_supplied.md).

- The multi-line errors produced by nested
  [`arg_or()`](https://ngreifer.github.io/arg/reference/arg_or.md)/[`arg_and()`](https://ngreifer.github.io/arg/reference/arg_or.md)
  now wrap at the console width, exactly as *cli* wraps a single-line
  error message, with continuation lines indented under the text they
  continue.

## *arg* 0.2.0

CRAN release: 2026-07-15

- Added
  [`arg_color()`](https://ngreifer.github.io/arg/reference/arg_color.md)
  (and variants) to check whether an argument corresponds to a valid
  color specification.

- Added
  [`arg_name()`](https://ngreifer.github.io/arg/reference/arg_index.md)
  and
  [`arg_names()`](https://ngreifer.github.io/arg/reference/arg_index.md)
  to check whether an argument is a vector of valid names of elements of
  an object.

- Added
  [`arg_ordered()`](https://ngreifer.github.io/arg/reference/arg_character.md)
  to check whether an argument is an ordered factor.

- [`arg_index()`](https://ngreifer.github.io/arg/reference/arg_index.md)
  and
  [`arg_indices()`](https://ngreifer.github.io/arg/reference/arg_index.md)
  now check names for arbitrary objects, not just matrices and data
  frames.

- [`arg_counts()`](https://ngreifer.github.io/arg/reference/arg_numeric.md)
  and
  [`arg_whole_numeric()`](https://ngreifer.github.io/arg/reference/arg_numeric.md)
  (and their scalar equivalents) now check whether a value is a whole
  number using
  [`rlang::is_integerish()`](https://rlang.r-lib.org/reference/is_integerish.html)
  instead of the criterion used by
  [`all.equal()`](https://rdrr.io/r/base/all.equal.html).

- Fixed a bug where the message provided to `.msg` (if any) was not
  evaluated in the correct environment.

- Fixed several typos in the documentation and in some error messages.

- Fixed bugs in processing some complicated nested messages produced by
  [`arg_and()`](https://ngreifer.github.io/arg/reference/arg_or.md) and
  [`arg_or()`](https://ngreifer.github.io/arg/reference/arg_or.md).

- Added a new logo.

- Added a testing suite.

## *arg* 0.1.1

CRAN release: 2026-05-27

- [`err()`](https://ngreifer.github.io/arg/reference/err.md),
  [`wrn()`](https://ngreifer.github.io/arg/reference/err.md), and
  [`msg()`](https://ngreifer.github.io/arg/reference/err.md) now pass
  arguments specified in `...` to
  [`rlang::abort()`](https://rlang.r-lib.org/reference/abort.html),
  [`rlang::warn()`](https://rlang.r-lib.org/reference/abort.html), and
  [`rlang::inform()`](https://rlang.r-lib.org/reference/abort.html),
  respectively.

- When an error is caused by a failure to process a given fixed argument
  (e.g., `bounds` in
  [`arg_gt()`](https://ngreifer.github.io/arg/reference/arg_between.md)
  or `len` in
  [`arg_length()`](https://ngreifer.github.io/arg/reference/arg_length.md)),
  that error is now thrown correctly in
  [`arg_or()`](https://ngreifer.github.io/arg/reference/arg_or.md),
  [`arg_and()`](https://ngreifer.github.io/arg/reference/arg_or.md),
  [`when_supplied()`](https://ngreifer.github.io/arg/reference/when_supplied.md),
  and
  [`when_not_null()`](https://ngreifer.github.io/arg/reference/when_supplied.md).
  Previously, it was bundled with the errors thrown to the ultimate user
  of the function `and_or()`, etc., was used in, which it made it
  confusing to diagnose.

- Fixed bugs with
  [`arg_or()`](https://ngreifer.github.io/arg/reference/arg_or.md),
  [`arg_and()`](https://ngreifer.github.io/arg/reference/arg_or.md),
  [`when_supplied()`](https://ngreifer.github.io/arg/reference/when_supplied.md),
  and
  [`when_not_null()`](https://ngreifer.github.io/arg/reference/when_supplied.md).

- Fixed a bug where an extra period might be added after an error
  message.

- When the empty string (`""`) is supplied to
  [`err()`](https://ngreifer.github.io/arg/reference/err.md), etc., it
  is no longer appended with a period.

- Improved error messages for
  [`arg_element()`](https://ngreifer.github.io/arg/reference/arg_element.md)
  and
  [`arg_not_element()`](https://ngreifer.github.io/arg/reference/arg_element.md).

- The `.msg` argument of `arg_*()` functions is now checked to ensure it
  is a string when not `NULL`.

## *arg* 0.1.0

CRAN release: 2026-04-09

- Initial CRAN submission.
