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

#include <algorithm>
#include <array>
#include <charconv>  // std::from_chars
#include <cmath>  // std::isfinite
#include <cstddef>  // std::ptrdiff_t
#include <fstream>
#include <iostream>
#include <iterator>
#include <string>
#include <string_view>
#include <system_error>
#include "mumu.hpp"
#include "utils.hpp"
#include "load_matches.hpp"


namespace {

  constexpr auto default_matches_size {4U};


  // valid entries passed the similarity threshold and refer to OTUs
  // present in the OTU table (entries can then still be skipped
  // because of their abundance order, which is legitimate)
  struct Match_list_counts {
    unsigned long int n_entries {0};
    unsigned long int n_valid {0};
    unsigned long int n_unknown {0};  // entries with OTUs absent from the OTU table
    std::string first_unknown;  // first of these entries, verbatim
  };


  // report entries with OTUs absent from the OTU table once, rather
  // than once per entry
  auto check_unknown_OTUs(Match_list_counts const &counts) -> void {
    if (counts.n_unknown == 0) { return; }
    warn("match list: ",
         std::to_string(counts.n_unknown) +
         " entries with OTUs absent from the OTU table (first one: " +
         counts.first_unknown + ")");
  }


  // %g-like formatting (6 significant digits): 84, 96.55
  [[nodiscard]]
  auto format_similarity(double const similarity) -> std::string {
    static constexpr auto buffer_size = std::size_t{32};
    static constexpr auto significant_digits = 6;
    std::array<char, buffer_size> buffer {};
    auto * const last_char = std::next(buffer.data(), static_cast<std::ptrdiff_t>(buffer.size()));
    auto const result = std::to_chars(buffer.data(), last_char, similarity,
                                      std::chars_format::general, significant_digits);
    return std::string{buffer.data(), result.ptr};
  }


  // warn when a non-empty match list contains no usable entry: the
  // run finishes normally, but no OTU can be merged
  auto check_match_list_usage(Match_list_counts const &counts,
                              Parameters const &parameters) -> void {
    if (counts.n_entries == 0 or counts.n_valid != 0) { return; }
    warn("match list: no usable entry (entries read: ",
         std::to_string(counts.n_entries) + "). Possible causes:\n"
         "\t- OTU names absent from the OTU table,\n"
         "\t- similarities below the --minimum_match threshold (" +
         format_similarity(parameters.minimum_match) + "),\n"
         "\t- similarities encoded as fractions (0-1.0) instead of percentages (0-100).");
  }


  auto check_n_columns(std::string const & line) -> void {
    static constexpr auto expected_n_sepchar = 2;
    auto const count = std::ranges::count(line, sepchar);
    if (count != expected_n_sepchar) {
      fatal("match list entry does not have three columns: " + line);
    }
  }


  auto extract_similarity(std::string_view buf,
                          std::string const & line) -> double {
    // DOS line endings: ignore the carriage return ending the line
    static constexpr auto carriage_return = '\r';
    if (buf.ends_with(carriage_return)) { buf.remove_suffix(1); }
    if (buf.empty()) {
      fatal("empty similarity value in line: " + line);
    }
    double result {};
    auto const * last_char = std::next(buf.data(), static_cast<std::ptrdiff_t>(buf.size()));
    auto const [stop_char, error] = std::from_chars(buf.data(), last_char, result);
    // the whole field must be a finite number (reject 97abc, nan, inf)
    if (error != std::errc{} or stop_char != last_char or not std::isfinite(result)) {
      fatal("illegal similarity value in line: " + line);
    }
    // similarities are percentages of identity
    static constexpr auto lowest_similarity {0.0};
    static constexpr auto highest_similarity {100.0};
    if (result < lowest_similarity or result > highest_similarity) {
      fatal("similarity value outside the 0-100 range in line: " + line);
    }
    return result;
  }

}  // namespace

// // work in progress: use operator overload to parse match list file
// #include <numeric>
// struct Match_line {
//   std::string query;
//   std::string hit;
//   float similarity {0.0};
// };

// std::istream& operator>>(std::istream& is, Match_line& line) {
//   Match_line new_line;
//   if(is >> std::ws
//      && std::getline(is, new_line.query, sepchar)
//      && std::getline(is, new_line.hit, sepchar)
//      && std::getline(is, new_line.similarity, sepchar))  // similarity = std::stof(buf); !!
//     {
//       line = new_line; // could do more validation here
//     }
//   return is;
// }


auto read_match_list(OTU_map &OTUs,
                     struct Parameters const &parameters) -> void {
  std::cout << "parse match list... ";
  // open input file
  std::ifstream match_list {parameters.match_list};
  if (not match_list) {
    fatal("can't open input file " + parameters.match_list);
  }

  // expect three columns
  std::string line;
  Match_list_counts counts;
  while (std::getline(match_list, line))
    {
      ++counts.n_entries;
      check_n_columns(line);
      auto const sep1 = line.find(sepchar);
      auto const sep2 = line.find(sepchar, sep1 + 1);
      auto const query = std::string_view{line}.substr(0, sep1);
      auto const hit   = std::string_view{line}.substr(sep1 + 1, sep2 - sep1 - 1);
      auto const buf   = std::string_view{line}.substr(sep2 + 1);

      auto const similarity {extract_similarity(buf, line)};

      // ignore matches below our similarity threshold
      if (similarity < parameters.minimum_match) { continue; }

      // ignore match entries that are not in the OTU table
      // (heterogeneous find: the string_view key is probed without
      // allocating a temporary std::string)
      auto const hit_entry = OTUs.find(hit);
      auto const query_entry = OTUs.find(query);
      if (hit_entry == OTUs.end() or query_entry == OTUs.end()) {
        if (counts.n_unknown == 0) { counts.first_unknown = line; }
        ++counts.n_unknown;
        continue;
      }
      ++counts.n_valid;

      auto const &hit_otu = hit_entry->second;
      auto &query_otu = query_entry->second;

      // ignore matches to lesser abundant OTUs
      if (query_otu.sum_reads >= hit_otu.sum_reads) {
        continue;
      }

      // // refactoring: ignore matches to or from empty OTUs
      // if (OTUs[query].sum_reads == 0 or hit_otu.sum_reads == 0) {
      //   continue;
      // }

      if (query_otu.matches.empty()) {
        query_otu.matches.reserve(default_matches_size);
      }
      query_otu.matches.push_back(Match {
          .similarity = similarity,
          .hit_sum_reads = hit_otu.sum_reads,
          .hit_spread = hit_otu.spread,
          .hit_input_order = hit_otu.input_order,
          // view the hit's key in the map, not the local 'line' buffer
          // that getline() overwrites on the next iteration
          .hit_id = hit_entry->first,}
        );  // no need to reserve(10)?
    }
  std::cout << "done\n";
  check_unknown_OTUs(counts);
  check_match_list_usage(counts, parameters);
}
