// MUMU

// Copyright (C) 2020-2026 Frederic Mahe

// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.

// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.

// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <http://www.gnu.org/licenses/>.

// Contact: Frederic Mahe <frederic.mahe@cirad.fr>,
// UMR PHIM, CIRAD - TA A-120/K
// Campus International de Baillarguet
// 34398 MONTPELLIER CEDEX 5
// France

#include <algorithm>  // std::ranges::count
#include <charconv>  // std::from_chars
#include <cmath>  // std::isfinite, std::trunc
#include <cstddef>  // std::ptrdiff_t
#include <cstdio>  // std::size_t
#include <fstream>
#include <iostream>
#include <iterator>  // std::next, std::distance
#include <numeric>
#include <ranges>
#include <string>
#include <string_view>
#include <system_error>  // std::errc
#include <utility>  // std::move
#include "mumu.hpp"
#include "utils.hpp"
#include "load_OTUs.hpp"


namespace {

  // position of a cell in the OTU table (1-based, first column holds
  // OTU names)
  struct Position {
    unsigned long int line {0};
    std::size_t column {0};
  };


  // missing values are read as 0, and reported once at the end
  struct Missing_values {
    unsigned long int n_empty {0};
    unsigned long int n_not_available {0};
    Position first_empty;
    Position first_not_available;
  };


  // state shared by all lines of the OTU table
  struct Table_context {
    unsigned int n_samples {0};
    unsigned long int line_number {1};  // header is line 1
    Missing_values missing;
  };


  [[nodiscard]]
  auto count_samples(std::string const &line) noexcept -> unsigned int {
    // number of column separators is equal to the number of samples
    return static_cast<unsigned int>(std::ranges::count(line, sepchar));
  }


  auto check_number_of_samples(unsigned int const number_of_samples) noexcept -> void {
    if (number_of_samples == 0) {
      warn("OTU table should have at least one sample");
    }
  }


  auto check_if_csv(std::string const &line) noexcept -> void {
    static constexpr auto csv_separator = ',';  // comma
    auto const n_separators = std::ranges::count(line, csv_separator);
    if (n_separators == 0) { return; }
    warn("commas in the OTU table header. Make sure the table is tsv, not csv");
  }


  auto skip_left_quote(std::string const &line,
                       std::size_t const first_sep) noexcept -> std::size_t {
    static constexpr auto quote = '"';
    auto const has_sep = first_sep != std::string::npos;
    auto const starts_with_quote = (not line.empty()) and (line.front() == quote);
    return (has_sep and starts_with_quote) ? std::size_t{1} : std::size_t{0};
  }


  auto skip_right_quote(std::string const &line,
                        std::size_t const first_sep) -> std::size_t {
    static constexpr auto quote = '"';
    auto const has_sep = first_sep != std::string::npos;
    // cases: ID, empty
    if (not has_sep) { return first_sep; }
    // case: \t
    if (first_sep == 0) { return first_sep; }
    // cases: I\t, "\t, ID"\t, ID\t, ""\t
    auto const ends_with_quote = (line.at(first_sep - 1) == quote);
    return ends_with_quote ? first_sep - 1 : first_sep;
  }


  auto get_OTU_id(std::string const &line,
                  std::size_t const first_sep) -> std::string_view {
    auto const id_start = skip_left_quote(line, first_sep);
    auto const id_end = skip_right_quote(line, first_sep);
    // clamp: a degenerate quoted field (e.g. a lone '"') can place the
    // end before the start; avoid the size_t underflow that would make
    // id_count wrap to npos
    auto const id_count = (id_end > id_start) ? id_end - id_start : std::size_t{0};
    return std::string_view{line}.substr(id_start, id_count);
  }


  [[nodiscard]]
  auto is_not_available(std::string_view const field) noexcept -> bool {
    // R writes missing values as NA, or "NA" when quoting is on
    static constexpr auto not_available = std::string_view{"NA"};
    static constexpr auto quoted_not_available = std::string_view{"\"NA\""};
    return (field == not_available) or (field == quoted_not_available);
  }


  [[noreturn]]
  auto report_invalid_count(std::string_view const field,
                            Position const &position,
                            std::string const &reason) -> void {
    fatal("OTU table, line " + std::to_string(position.line) +
          ", column " + std::to_string(position.column) + ": " + reason +
          " (\"" + std::string{field} + "\")");
  }


  // a value that is not a plain integer: missing values are read as 0,
  // integral values written as floating-point numbers (5.0, 1e+05) are
  // accepted, anything else is fatal
  [[nodiscard]]
  auto parse_unusual_count(std::string_view const field,
                           Position const &position,
                           Missing_values &missing) -> unsigned long int {
    if (field.empty()) {
      if (missing.n_empty == 0) { missing.first_empty = position; }
      ++missing.n_empty;
      return 0;
    }
    if (is_not_available(field)) {
      if (missing.n_not_available == 0) { missing.first_not_available = position; }
      ++missing.n_not_available;
      return 0;
    }
    double value {};
    auto const * last_char = std::next(field.data(), static_cast<std::ptrdiff_t>(field.size()));
    auto const [stop_char, error] = std::from_chars(field.data(), last_char, value);
    if (error == std::errc::result_out_of_range) {
      report_invalid_count(field, position, "abundance value is too large");
    }
    if (error != std::errc{} or stop_char != last_char or not std::isfinite(value)) {
      report_invalid_count(field, position, "abundance value is not a number");
    }
    if (value < 0.0) {
      report_invalid_count(field, position, "abundance value is negative");
    }
    if (value != std::trunc(value)) {
      report_invalid_count(field, position, "abundance value is not an integer");
    }
    // 2^64: smallest double that does not fit in a 64-bit unsigned integer
    static constexpr auto too_large = 0x1p64;
    if (value >= too_large) {
      report_invalid_count(field, position, "abundance value is too large");
    }
    return static_cast<unsigned long int>(value);
  }


  auto report_missing_values(Missing_values const &missing) -> void {
    auto const describe = [](unsigned long int const count,
                             std::string const &kind,
                             Position const &first) -> std::string {
      return std::to_string(count) + " " + kind + " read as 0, first at line " +
        std::to_string(first.line) + ", column " + std::to_string(first.column);
    };
    if (missing.n_empty != 0) {
      warn("OTU table: ",
           describe(missing.n_empty, "empty cell(s)", missing.first_empty));
    }
    if (missing.n_not_available != 0) {
      warn("OTU table: ",
           describe(missing.n_not_available, "NA value(s)", missing.first_not_available));
    }
  }


  auto parse_each_otu(OTU_map &OTUs,
                      std::string const &line,
                      Table_context &context) -> void {
    auto const n_samples = context.n_samples;
    auto const first_sep {line.find_first_of(sepchar)};
    auto const OTU_id = get_OTU_id(line, first_sep);

    // strengthening: check for empty OTU_id?
    // insert the new entry and check for duplicates in a single lookup:
    // try_emplace leaves the map untouched (inserted == false) when the
    // id already exists, so we build the OTU in place afterwards
    // (the key is materialised as a prvalue, so try_emplace moves it
    // into the node instead of copying it; C++20 has no heterogeneous
    // try_emplace, that is P2363 in C++26)
    auto const [entry, inserted] = OTUs.try_emplace(std::string{OTU_id});
    if (not inserted) {
      fatal("duplicated OTU name: " + std::string{OTU_id});
    }
    OTU &otu = entry->second;

    // get abundance values (rest of the line, we know there are n samples)
    // the map scrambles order; each line inserts exactly one OTU (duplicates
    // are fatal above), so the running entry count is this OTU's input order
    otu.input_order = OTUs.size();
    otu.samples.reserve(n_samples);
    // each separator starts a new cell, possibly empty (even at the end
    // of the line); a line without separator has no cell
    auto const has_cells = (first_sep != std::string::npos);
    auto remaining = has_cells ? std::string_view{line}.substr(first_sep + 1) : std::string_view{};
    while (has_cells) {
      unsigned long int value {};
      auto const * last_char = std::next(remaining.data(), static_cast<std::ptrdiff_t>(remaining.size()));
      auto const [stop_char, error] = std::from_chars(remaining.data(), last_char, value);
      auto const n_parsed = static_cast<std::size_t>(std::distance(remaining.data(), stop_char));
      if (error == std::errc{} and stop_char != last_char and *stop_char == sepchar) {
        // fast path: from_chars stopped on the separator, no need to
        // search for it
        otu.samples.push_back(value);
        remaining.remove_prefix(n_parsed + 1);
        continue;
      }
      // slow path: last value of the line, or unusual value (the
      // characters parsed by from_chars contain no separator)
      auto const next_sep = remaining.find(sepchar, n_parsed);
      auto field = remaining.substr(0, next_sep);
      // DOS line endings: ignore the carriage return ending the line
      static constexpr auto carriage_return = '\r';
      if (next_sep == std::string_view::npos and field.ends_with(carriage_return)) {
        field.remove_suffix(1);
      }
      auto const is_plain_integer = (error == std::errc{}) and (n_parsed == field.size());
      if (is_plain_integer) {
        otu.samples.push_back(value);
      } else {
        // columns are 1-based, first column holds OTU names
        auto const position = Position{.line = context.line_number,
                                       .column = otu.samples.size() + 2};
        otu.samples.push_back(parse_unusual_count(field, position, context.missing));
      }
      if (next_sep == std::string_view::npos) { break; }
      remaining.remove_prefix(next_sep + 1);
    }

    // sanity check
    if (otu.samples.size() != n_samples) {
      fatal("variable number of columns in OTU table");
    }

    // compute derived values (spread and total number of reads)
    auto has_reads = [](auto const n_reads) -> bool { return n_reads != 0; };
    otu.spread = static_cast<unsigned int>(std::ranges::count_if(otu.samples, has_reads));
    otu.sum_reads = std::accumulate(otu.samples.begin(), otu.samples.end(), 0UL);
  }

} // namespace


auto read_otu_table(OTU_map &OTUs,
                    struct Parameters const &parameters) -> std::string {
  std::cout << "parse OTU table... ";
  // input file, buffer
  std::ifstream otu_table {parameters.otu_table};
  if (not otu_table) {
    fatal("can't open input file " + parameters.otu_table);
  }

  // first line: kept verbatim and returned so write_table() can emit it
  // as the header of the new OTU table
  std::string header;
  std::getline(otu_table, header);
  Table_context context {.n_samples = count_samples(header), .missing = {}};
  check_number_of_samples(context.n_samples);
  check_if_csv(header);

  // parse other lines, and map the values
  std::string line;
  while (std::getline(otu_table, line)) {
    ++context.line_number;
    parse_each_otu(OTUs, line, context);
  }
  std::cout << "done, " << OTUs.size() << " entries\n";
  report_missing_values(context.missing);

  return header;
}
