#pragma once

#include <iterator>

#if defined(_MSC_VER) && !defined(__clang__)
#ifndef __attribute__
#define __attribute__(...)
#endif
#ifndef __builtin_expect
#define __builtin_expect(expression, expected) (expression)
#endif
#endif
