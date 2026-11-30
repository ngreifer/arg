# The call attached to a condition raised by err(), wrn(), msg(), and the
# checks, when they are called from another package. This needs a package with
# a real namespace, so the fixture package in fixtures/argcalltoy is installed
# into a temporary library the first time it is needed.
local_argcalltoy <- function() {
  skip_on_cran()

  if (!isNamespaceLoaded("argcalltoy")) {
    lib <- tempfile("argcalltoy_lib")
    dir.create(lib)

    utils::install.packages(test_path("fixtures", "argcalltoy"), lib = lib,
                            repos = NULL, type = "source", quiet = TRUE)

    loadNamespace("argcalltoy", lib.loc = lib)
  }

  invisible()
}

cnd_call <- function(expr) {
  rlang::catch_cnd(expr) |>
    conditionCall()
}

test_that("err() reports the exported function when the error is raised in an internal helper", {
  local_argcalltoy()

  expect_identical(cnd_call(argcalltoy::direct(1)),
                   quote(argcalltoy::direct(1)))
})

test_that("err() reports the exported function when the helper is reached through a base function", {
  local_argcalltoy()

  expect_identical(cnd_call(argcalltoy::via_anon_lapply(1)),
                   quote(argcalltoy::via_anon_lapply(1)))
  expect_identical(cnd_call(argcalltoy::via_lapply(1)),
                   quote(argcalltoy::via_lapply(1)))
  expect_identical(cnd_call(argcalltoy::via_do_call(1)),
                   quote(argcalltoy::via_do_call(1)))
  expect_identical(cnd_call(argcalltoy::via_handlers(1)),
                   quote(argcalltoy::via_handlers(1)))
})

test_that("err() reports the exported function when the helper is reached through a closure", {
  local_argcalltoy()

  expect_identical(cnd_call(argcalltoy::via_closure_helper(1)),
                   quote(argcalltoy::via_closure_helper(1)))
  expect_identical(cnd_call(argcalltoy::via_closure(1)),
                   quote(argcalltoy::via_closure(1)))
})

test_that("err() reports the exported function when the helper is a callback run by stats", {
  local_argcalltoy()

  expect_identical(cnd_call(argcalltoy::via_stats(1)),
                   quote(argcalltoy::via_stats(1)))
})

test_that("err() reports the generic when the helper is reached through an S3 method", {
  local_argcalltoy()

  expect_identical(cnd_call(argcalltoy::generic(1)),
                   quote(argcalltoy::generic(1)))
})

test_that("err() reports the outermost exported function of the package", {
  local_argcalltoy()

  expect_identical(cnd_call(argcalltoy::via_nested(1)),
                   quote(argcalltoy::via_nested(1)))
})

test_that("err() does not report a user's function that calls the package", {
  local_argcalltoy()

  user_fun <- function() argcalltoy::direct(1)
  environment(user_fun) <- globalenv()

  expect_identical(cnd_call(user_fun()),
                   quote(argcalltoy::direct(1)))

  user_anon <- function() sapply(1, function(i) argcalltoy::via_anon_lapply(i))
  environment(user_anon) <- globalenv()

  expect_identical(cnd_call(user_anon()),
                   quote(argcalltoy::via_anon_lapply(i)))

  # The frame's call is `FUN(X[[i]], ...)`, which names no exported function
  expect_null(cnd_call(lapply(1, argcalltoy::direct)))
})

test_that("checks, wrn(), and msg() report the exported function when reached through a base function", {
  local_argcalltoy()

  expect_identical(cnd_call(argcalltoy::check_via_lapply("a")),
                   quote(argcalltoy::check_via_lapply("a")))
  expect_identical(cnd_call(argcalltoy::or_via_lapply(TRUE)),
                   quote(argcalltoy::or_via_lapply(TRUE)))
  expect_identical(cnd_call(argcalltoy::when_via_lapply("a")),
                   quote(argcalltoy::when_via_lapply("a")))
  expect_identical(cnd_call(argcalltoy::wrn_via_lapply(1)),
                   quote(argcalltoy::wrn_via_lapply(1)))
  expect_identical(cnd_call(argcalltoy::msg_via_lapply(1)),
                   quote(argcalltoy::msg_via_lapply(1)))
})

test_that("err() reports the generic when the helper is reached through a method for a base generic", {
  local_argcalltoy()

  # The method is a registered S3 method, so its frame is reported; R records
  # its call as `summary.argcalltoy(obj)`, which is reported as a call to the
  # generic
  obj <- argcalltoy::make_toy()

  expect_identical(cnd_call(summary(obj)),
                   quote(summary(obj)))

  # A method called directly is reported as it was called
  expect_identical(cnd_call(argcalltoy:::summary.argcalltoy(obj)),
                   quote(argcalltoy:::summary.argcalltoy(obj)))
})

test_that("err() reports an exported function created by a function factory in base", {
  local_argcalltoy()

  # Vectorize() returns a function whose frame is labeled with base, so it is
  # recognized by being the exported function itself
  expect_identical(cnd_call(argcalltoy::via_vectorize(1:2)),
                   quote(argcalltoy::via_vectorize(1:2)))
})

test_that("arg_or() finds an internal check function of the package that calls it", {
  local_argcalltoy()

  expect_no_condition(argcalltoy::or_internal_check(NULL))
  expect_no_condition(argcalltoy::or_internal_check(argcalltoy::make_toy()))

  cnd <- rlang::catch_cnd(argcalltoy::or_internal_check(1))
  expect_match(conditionMessage(cnd), "`x` must be a toy", fixed = TRUE)
  expect_identical(conditionCall(cnd), quote(argcalltoy::or_internal_check(1)))
})
