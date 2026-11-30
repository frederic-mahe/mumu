#!/bin/bash -
# shellcheck disable=SC2015

## Declare a color code for test results
RED="\033[1;31m"
GREEN="\033[1;32m"
NO_COLOR="\033[0m"

failure () {
    printf "%bFAIL%b: %s\n" "${RED}" "${NO_COLOR}" "${1}"
    exit 1
}

success () {
    printf "%bPASS%b: %s\n" "${GREEN}" "${NO_COLOR}" "${1}"
}


## use the first mumu binary in $PATH by default, unless user wants
## to test another binary
MUMU=$(which mumu 2> /dev/null)
[[ "${1}" ]] && MUMU="$(readlink -f "${1}")"

DESCRIPTION="check if mumu is executable"
[[ -x "${MUMU}" ]] && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"


#*****************************************************************************#
#                                                                             #
#                                  Interface                                  #
#                                                                             #
#*****************************************************************************#

## Print a header
SECTION_NAME="mumu: interface tests"
LINE=$(printf '%.0s-' {1..76})
printf "# %s %s\n" "${LINE:${#SECTION_NAME}}" "${SECTION_NAME}"


## ------------------------------------------------------------------ No option

## No option
DESCRIPTION="mumu aborts when no option is specified"
"${MUMU}" > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"


## ----------------------------------------------- options --version and --help

## GNU tools write help and version messages to stdout
for OPTION in "-h" "--help" "-v" "--version" ; do
    DESCRIPTION="${OPTION} writes to standard output"
    "${MUMU}" "${OPTION}" | grep -q "." && \
        success "${DESCRIPTION}" || \
            failure "${DESCRIPTION}"
done

## GNU tools write help and version messages to stdout, not to stderr
for OPTION in "-h" "--help" "-v" "--version" ; do
    DESCRIPTION="${OPTION} doesn't write to standard error"
    "${MUMU}" "${OPTION}" 2>&1 > /dev/null | grep -q "." && \
        failure "${DESCRIPTION}" || \
            success "${DESCRIPTION}"
done

## Return status should be 0 after -h and -v (GNU standards)
for OPTION in "-h" "--help" "-v" "--version" ; do
    DESCRIPTION="return status should be 0 after ${OPTION}"
    "${MUMU}" "${OPTION}" > /dev/null && \
        success "${DESCRIPTION}" || \
            failure "${DESCRIPTION}"
done

## -h output contains the program name
DESCRIPTION="-h writes meaningful content (contains 'mumu')"
"${MUMU}" -h 2>/dev/null | \
    grep -q "mumu" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"


## -------------------------------------------------------- mandatory arguments

## mumu stops with an error if no argument is given
DESCRIPTION="mumu stops with an error if no argument is given"
"${MUMU}" > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

## mumu outputs a warning if an unknow option is passed
DESCRIPTION="mumu outputs a warning if an unknow option is passed"
"${MUMU}" \
    -z 2>&1 | \
    grep -q "^Warning: unknown option" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

## mumu stops with an error if '--otu_table file' is missing
DESCRIPTION="mumu stops with an error if '--otu_table file' is missing"
"${MUMU}" 2>&1 | \
    grep -q "\-\-otu_table" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

## mumu stops with an error if '--match_list file' is missing
DESCRIPTION="mumu stops with an error if '--match_list file' is missing"
OTU_TABLE=$(mktemp)
"${MUMU}" --otu_table "${OTU_TABLE}" 2>&1 | \
    grep -q "\-\-match_list" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}"

## mumu stops with an error if '--new_otu_table file' is missing
DESCRIPTION="mumu stops with an error if '--new_otu_table file' is missing"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
"${MUMU}" --otu_table "${OTU_TABLE}" --match_list "${MATCH_LIST}" 2>&1 | \
    grep -q "\-\-new_otu_table" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

## mumu stops with an error if '--log file' is missing
DESCRIPTION="mumu stops with an error if '--log file' is missing"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" 2>&1 | \
    grep -q "\-\-log" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"

## mumu needs only four mandatory parameters
DESCRIPTION="mumu needs only four mandatory parameters"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu rejects a file with a name starting with a dash (POSIX
## requires to accept them!)
DESCRIPTION="mumu rejects a file with a name starting with a dash"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG="-mylog.log"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log -- "${LOG}" > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" -- "${LOG}"
# mumu takes '--' as the log filename, and creates a file named '--'
rm -f ./--

## mumu accepts empty input files (no error)
DESCRIPTION="mumu accepts empty input files (no error)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## some user (root, sudo) can bypass all permission settings, making
## these tests pointless
if [[ "$(whoami)" != "root" ]] && grep -q -v "sudo" <(groups "$(whoami)") ; then

    ## mumu stops with an error if input files can't be read
    DESCRIPTION="mumu stops with an error if input files can\'t be read (1)"
    OTU_TABLE=$(mktemp)
    MATCH_LIST=$(mktemp)
    NEW_OTU_TABLE=$(mktemp)
    LOG=$(mktemp)
    chmod a-r "${OTU_TABLE}"
    "${MUMU}" \
        --otu_table "${OTU_TABLE}" \
        --match_list "${MATCH_LIST}" \
        --new_otu_table "${NEW_OTU_TABLE}" \
        --log "${LOG}" 2>&1 | \
        grep -q "^Error:" && \
        success "${DESCRIPTION}" || \
            failure "${DESCRIPTION}"
    chmod a+r "${OTU_TABLE}"
    rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

    ## mumu stops with an error if input files can't be read
    DESCRIPTION="mumu stops with an error if input files can\'t be read (2)"
    OTU_TABLE=$(mktemp)
    MATCH_LIST=$(mktemp)
    NEW_OTU_TABLE=$(mktemp)
    LOG=$(mktemp)
    chmod a-r "${MATCH_LIST}"
    "${MUMU}" \
        --otu_table "${OTU_TABLE}" \
        --match_list "${MATCH_LIST}" \
        --new_otu_table "${NEW_OTU_TABLE}" \
        --log "${LOG}" 2>&1 | \
        grep -q "^Error:" && \
        success "${DESCRIPTION}" || \
            failure "${DESCRIPTION}"
    chmod a+r "${MATCH_LIST}"
    rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

    ## mumu stops with an error if output files can't be overwritten
    DESCRIPTION="mumu stops with an error if output files can\'t be overwritten (1)"
    OTU_TABLE=$(mktemp)
    MATCH_LIST=$(mktemp)
    NEW_OTU_TABLE=$(mktemp)
    LOG=$(mktemp)
    chmod a-w "${NEW_OTU_TABLE}"
    "${MUMU}" \
        --otu_table "${OTU_TABLE}" \
        --match_list "${MATCH_LIST}" \
        --new_otu_table "${NEW_OTU_TABLE}" \
        --log "${LOG}" 2>&1 | \
        grep -q "^Error:" && \
        success "${DESCRIPTION}" || \
            failure "${DESCRIPTION}"
    chmod a+w "${NEW_OTU_TABLE}"
    rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

    ## mumu outputs a warning if output files can't be overwritten
    DESCRIPTION="mumu outputs a warning if output files can\'t be overwritten (2)"
    OTU_TABLE=$(mktemp)
    MATCH_LIST=$(mktemp)
    NEW_OTU_TABLE=$(mktemp)
    LOG=$(mktemp)
    chmod -w "${LOG}"
    "${MUMU}" \
        --otu_table "${OTU_TABLE}" \
        --match_list "${MATCH_LIST}" \
        --new_otu_table "${NEW_OTU_TABLE}" \
        --log "${LOG}" 2>&1 | \
        grep -q "^Error:" && \
        success "${DESCRIPTION}" || \
            failure "${DESCRIPTION}"
    chmod +w "${LOG}"
    rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"
fi

## mumu can write to the null device
DESCRIPTION="mumu can write to the null device"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

## mumu clobbers output files
DESCRIPTION="mumu clobbers output files"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
echo "older data" > "${LOG}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
grep -q "older data" "${LOG}" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts duplicated parameters (last one is used)
DESCRIPTION="mumu accepts duplicated parameters (last one is used)"
OTU_TABLE=$(mktemp)
OTU_TABLE2=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --otu_table "${OTU_TABLE2}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${OTU_TABLE2}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## when --otu_table is given twice, the last value is used
DESCRIPTION="mumu uses the last --otu_table when the option is given twice"
NEW_OTU_TABLE=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nFIRST\t1\n") \
    --otu_table <(printf "OTUs\ts1\nSECOND\t2\n") \
    --match_list <(printf "") \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null 2>&1
grep -qw "SECOND" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${NEW_OTU_TABLE}"
unset NEW_OTU_TABLE

## mumu accepts the short options -o, -m, -n and -l
DESCRIPTION="mumu accepts the short options -o, -m, -n and -l"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    -o "${OTU_TABLE}" \
    -m "${MATCH_LIST}" \
    -n "${NEW_OTU_TABLE}" \
    -l "${LOG}" > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"


## --------------------------------------------------------- optional arguments

## mumu accepts optional parameters
DESCRIPTION="mumu accepts optional parameters"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_match 84.0 \
    --minimum_ratio_type min \
    --minimum_ratio 1.0 \
    --minimum_relative_cooccurrence 0.95 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts optional parameters (short names)
DESCRIPTION="mumu accepts optional parameters (short names)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    -a 84.0 \
    -b min \
    -c 1.0 \
    -d 0.95 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu outputs a warning for unknown parameters (short)
DESCRIPTION="mumu outputs a warning for unknown parameters (short)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    -z 2>&1 | \
    grep -qE "invalid|unrecognized" &&
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_match 50 <= x <= 100
DESCRIPTION="mumu accepts minimum_match 50 <= x <= 100"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_match 75.0 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_match = 50.0 (exact lower boundary)
DESCRIPTION="mumu accepts minimum_match = 50.0 (lower boundary)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_match 50.0 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_match = 100.0 (exact upper boundary)
DESCRIPTION="mumu accepts minimum_match = 100.0 (upper boundary)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_match 100.0 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_match < 50.0
DESCRIPTION="mumu stops with an error if minimum_match < 50.0"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_match 49.9 > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_match > 100
DESCRIPTION="mumu stops with an error if minimum_match > 100"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_match 100.1 > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## std::from_chars parses "nan"/"inf", which would otherwise slip past
## the numeric range checks (every comparison with NaN is false)
## mumu stops with an error if minimum_match is not finite (nan)
DESCRIPTION="mumu stops with an error if minimum_match is nan"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_match nan > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_match is not finite (inf)
DESCRIPTION="mumu stops with an error if minimum_match is inf"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_match inf > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_ratio is not finite (inf)
DESCRIPTION="mumu stops with an error if minimum_ratio is inf"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio inf > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_relative_cooccurrence is not finite (nan)
DESCRIPTION="mumu stops with an error if minimum_relative_cooccurrence is nan"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_relative_cooccurrence nan > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_ratio values greater than zero
DESCRIPTION="mumu accepts minimum_ratio values greater than zero"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio 10 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_ratio values strictly greater than zero (near-zero boundary)
DESCRIPTION="mumu accepts minimum_ratio > 0 (near-zero boundary)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio 0.000001 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_ratio = 0
DESCRIPTION="mumu stops with an error if minimum_ratio = zero"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio 0 > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_ratio is negative
DESCRIPTION="mumu stops with an error if minimum_ratio is negative"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio -1 > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_ratio_type min
DESCRIPTION="mumu accepts minimum_ratio_type min"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio_type min > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_ratio_type avg
DESCRIPTION="mumu accepts minimum_ratio_type avg"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio_type avg > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_ratio_type is not min or avg
DESCRIPTION="mumu stops with an error if minimum_ratio_type is not min or avg"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio_type mvg > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## minimum_ratio_type is case-sensitive: 'MIN' is not a valid value
DESCRIPTION="mumu stops with an error if minimum_ratio_type is uppercase 'MIN'"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_ratio_type MIN > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts deprecated option spelling
DESCRIPTION="mumu accepts deprecated option spelling"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_relative_cooccurence 0.5 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_relative_cooccurrence values
DESCRIPTION="mumu accepts minimum_relative_cooccurrence values"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_relative_cooccurrence 0.5 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts minimum_relative_cooccurrence = 1 (upper boundary)
DESCRIPTION="mumu accepts minimum_relative_cooccurrence = 1 (upper boundary)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_relative_cooccurrence 1.0 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu silently accepts duplicated options
DESCRIPTION="mumu silently accepts duplicated options"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_relative_cooccurrence 0.5 \
    --minimum_relative_cooccurence 0.5 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_relative_cooccurrence is null
DESCRIPTION="mumu stops with an error if minimum_relative_cooccurrence = zero"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_relative_cooccurrence 0 > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu stops with an error if minimum_relative_cooccurrence is greater than 1
DESCRIPTION="mumu stops with an error if minimum_relative_cooccurrence > 1"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --minimum_relative_cooccurrence 1.1 > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu is not yet multithreaded
DESCRIPTION="mumu warns that it is not yet multithreaded"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --threads 2 2>&1 > /dev/null | \
    grep -qw "Warning: mumu is not yet multithreaded" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts thread values
DESCRIPTION="mumu accepts thread values"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --threads 1 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu accepts thread values (2)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" \
    --threads 2 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu accepts thread values (short)
DESCRIPTION="mumu accepts thread values (short)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null \
    -t 1 > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

## mumu refuses null thread value
DESCRIPTION="mumu refuses null thread value"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null \
    --threads 0 > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

## mumu refuses high thread value
DESCRIPTION="mumu refuses high thread value (255 threads max)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null \
    --threads 256 > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

## mumu stops with an error if the OTU table is not properly formatted
DESCRIPTION="mumu stops with an error if the OTU table has a variable number of columns"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts1\nA\t5\nB\t1\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu stops with an error message if the OTU table has a variable number of columns"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts1\nA\t5\nB\t1\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu stops with an error if a line has an extra empty cell (trailing tab)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\t\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if a line has fewer cells than the header"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\nA\t5\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if a line has no cell (OTU name only)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if a line has no cell (numerical OTU name only)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\n123\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu reads an empty last cell as 0 (line ending with a tab)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\nA\t5\t\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qx "A.5.0" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu warns about an empty last cell (line ending with a tab)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\nA\t5\t\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: OTU table: 1 empty cell(s) read as 0, first at line 2, column 3" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu reads an empty last cell as 0 (line ending with a tab and a carriage return)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\nA\t5\t\r\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qx "A.5.0" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu accepts a header and lines ending with a tab (empty last sample name and cells)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\t\nA\t5\t\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qx "A.5.0" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"


if which unix2dos > /dev/null ; then
    DESCRIPTION="mumu accepts OTU table in DOS format"
    "${MUMU}" \
        --otu_table <(printf "OTUs\ts1\nA\t5\n" | unix2dos) \
        --match_list <(printf "") \
        --new_otu_table /dev/null \
        --log /dev/null > /dev/null 2>&1 && \
        success "${DESCRIPTION}" || \
            failure "${DESCRIPTION}"

    DESCRIPTION="mumu accepts OTU table in DOS format, output header line contains CR chars"
    "${MUMU}" \
        --otu_table <(printf "OTUs\ts1\nA\t5\n" | unix2dos) \
        --match_list <(printf "") \
        --new_otu_table >(grep -q $'\r' && \
                              success "${DESCRIPTION}" || \
                                  failure "${DESCRIPTION}") \
        --log /dev/null > /dev/null 2>&1
fi

DESCRIPTION="mumu accepts positive integer abundance values in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is negative in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t-1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu reports line and column of a negative abundance value in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t-1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 2, column 2: abundance value is negative" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

## 18446744073709551615 (2^64 - 1) is the maximum value for an unsigned 64-bit integer.
## Passing it directly must be accepted and preserved in the output.
DESCRIPTION="mumu accepts 18446744073709551615 (2^64 - 1) as abundance and round-trips correctly"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t18446744073709551615\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qw "18446744073709551615$" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is greater than 2^64 - 1"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t18446744073709551616\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 2, column 2: abundance value is too large" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is a decimal in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5.1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu reports line and column of a decimal abundance value in the OTU table (5.1)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5.1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 2, column 2: abundance value is not an integer" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is a decimal in the OTU table (0.1)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t0.1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu accepts decimal abundance values without fractional part in the OTU table (0.0 -> 0)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t0.0\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qw "0$" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu accepts decimal abundance values without fractional part in the OTU table (5.0 -> 5)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5.0\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qw "5$" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is a decimal in the OTU table (0.1, error message)"
# use a subshell to mask the exception message
("${MUMU}" \
     --otu_table <(printf "OTUs\ts1\nA\t0.1\n") \
     --match_list <(printf "") \
     --new_otu_table /dev/null \
     --log /dev/null 2>&1 > /dev/null | \
     grep -q "^Error: ") && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is a decimal without an integral part in the OTU table (.1)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t.1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is a decimal in the OTU table (5.9)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5.9\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu accepts abundance values in scientific notation in the OTU table (1e+05 -> 100000)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1e+05\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qw "100000$" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu accepts abundance values in scientific notation in the OTU table (1E5 -> 100000)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1E5\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qw "100000$" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value in scientific notation is not an integer (1e-1)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1e-1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 2, column 2: abundance value is not an integer" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is not a number (12S)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t12S\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 2, column 2: abundance value is not a number" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is not a number (text)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\tBacteria\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 2, column 2: abundance value is not a number" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is not a number (inf)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\tinf\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 2, column 2: abundance value is not a number" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu reports the column of an invalid abundance value in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\ts3\nA\t1\t2\tx\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 2, column 4: " && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu reports the line of an invalid abundance value in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1\nB\t2\nC\tx\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: OTU table, line 4, column 2: " && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu silently converts non-numerical abundance values to 0 in the OTU table (NA -> 0)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts1\nA\t5\nB\tNA\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qw "0$" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu converts quoted NA abundance values to 0 in the OTU table (\"NA\" -> 0)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t\"NA\"\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qw "0$" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu warns when NA abundance values are converted to 0 in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\tNA\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: OTU table: 1 NA value(s) read as 0, first at line 2, column 2" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu warns only once when NA abundance values are converted to 0 in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\nA\tNA\tNA\nB\tNA\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -c "^Warning: OTU table: .* NA value(s)" | \
    grep -qx "1" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an abundance value is a lowercase na in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\tna\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu converts empty abundance values to 0 in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\nA\t\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2> /dev/null | \
    grep -qw "0" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu warns when empty abundance values are converted to 0 in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\nA\t\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: OTU table: 1 empty cell(s) read as 0, first at line 2, column 2" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu warns only once when empty abundance values are converted to 0 in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\ts3\nA\t\t\t1\nB\t\t\t2\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -c "^Warning: OTU table: .* empty cell(s)" | \
    grep -qx "1" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu does not warn about empty cells when there are none in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: OTU table: .* empty cell(s)" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

## mumu stops with an error if the match list is not properly formatted
DESCRIPTION="mumu stops with an error if the match list > 3 columns"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "A\tB\t96.5\nB\tA\t96.5\textra\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu stops with an error message if the match list > 3 columns"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "A\tB\t96.5\textra\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error:" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu stops with an error message if the match list < 3 columns"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "A\tB\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error:" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu stops with an error if the match list similarity is empty"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "A\tB\t\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu stops with an error if the match list has a non-numerical value (NA)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "A\tB\tNA\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu stops with an error if a match list similarity has trailing characters (97abc)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t97abc\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: illegal similarity value" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if a match list similarity has a trailing space"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t97 \n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: illegal similarity value" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if a match list similarity is not a number (nan)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\tnan\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: illegal similarity value" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if a match list similarity is infinite (inf)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\tinf\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: illegal similarity value" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu accepts a match list similarity followed by a carriage return (DOS format)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t97.0\r\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: illegal similarity value" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu accepts a match list similarity in scientific notation (9.7e1)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t9.7e1\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: illegal similarity value" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if a match list similarity is greater than 100"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t100.1\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: similarity value outside the 0-100 range" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if a match list similarity is negative"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t-5\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: similarity value outside the 0-100 range" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu accepts a match list similarity of 100"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t100\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: similarity value outside the 0-100 range" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu accepts a match list similarity of 0"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t0\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Error: similarity value outside the 0-100 range" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu warns if no match list entry can be used (similarities encoded as fractions)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t0.97\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: match list: no usable entry" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu warns if no match list entry can be used (similarities below the threshold)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t80.0\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: match list: no usable entry" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu warns if no match list entry can be used (OTU names absent from the OTU table)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tC\t97.0\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: match list: no usable entry" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu does not warn if match list entries are only rejected because of their abundance order"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "A\tB\t97.0\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: match list: no usable entry" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu does not warn if at least one match list entry can be used"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t0.97\nB\tA\t97.0\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: match list: no usable entry" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu does not warn about unusable entries if the match list is empty"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: match list: no usable entry" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu gives the --minimum_match threshold when no match list entry can be used"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t5\nB\t1\n") \
    --match_list <(printf "B\tA\t0.97\n") \
    --new_otu_table /dev/null \
    --minimum_match 96.55 \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "threshold (96.55)" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu can read from a substitution process"
MATCH_LIST=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t2\nB\t1\n") \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${MATCH_LIST}"

DESCRIPTION="mumu can write to a substitution process"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t2\nB\t1\n") \
    --match_list /dev/null \
    --log /dev/null \
    --new_otu_table >(grep -q "." && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") \
    > /dev/null

DESCRIPTION="mumu can read from a named pipe"
FIFO=$(mktemp -u)
NEW_OTU_TABLE=$(mktemp)
mkfifo "${FIFO}"
"${MUMU}" \
    --otu_table "${FIFO}" \
    --match_list /dev/null \
    --log /dev/null \
    --new_otu_table "${NEW_OTU_TABLE}" > /dev/null 2>&1 &
printf "OTUs\ts1\nA\t2\nB\t1\n" > "${FIFO}"
wait
diff -q <(printf "OTUs\ts1\nA\t2\nB\t1\n") "${NEW_OTU_TABLE}" > /dev/null && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${FIFO}" "${NEW_OTU_TABLE}"
unset FIFO NEW_OTU_TABLE


# match can be a subset of table, but not the other way around.
DESCRIPTION="mumu skips match entries that are not in the OTU table"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t2\nB\t1\n" > "${OTU_TABLE}"
printf "A\tC\t96.5\nC\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

# extra entries should be discarded and not be present in the new OTU table
DESCRIPTION="mumu skips match entries that are not in the OTU table (not in output table)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t2\nB\t1\n" > "${OTU_TABLE}"
printf "A\tC\t96.5\nC\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
grep -oq "C" "${NEW_OTU_TABLE}" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu warns about match entries that are not in the OTU table (warning)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t2\nB\t1\n" > "${OTU_TABLE}"
printf "A\tC\t96.5\nC\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" 2>&1 > /dev/null | \
    grep -q "^Warning: " && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu warns only once about match entries that are not in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t2\nB\t1\n") \
    --match_list <(printf "A\tC\t96.5\nC\tA\t96.5\nB\tA\t96.5\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -c "absent from the OTU table" | \
    grep -qx "1" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu counts match entries that are not in the OTU table, and shows the first one"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t2\nB\t1\n") \
    --match_list <(printf "B\tA\t96.5\nA\tC\t96.5\nC\tA\t96.5\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 > /dev/null | \
    grep -q "^Warning: match list: 2 entries with OTUs absent from the OTU table (first one: A.C.96.5)" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu accepts more than 10 match entries per parent"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts\nA\t9\nB\t1\nC\t1\nD\t1\nE\t1\nF\t1\nG\t1\nH\t1\nI\t1\nJ\t1\nK\t1\nL\t1\n" > "${OTU_TABLE}"
printf "B\tA\t99\nC\tA\t99\nD\tA\t99\nE\tA\t99\nF\tA\t99\nG\tA\t99\nH\tA\t99\nI\tA\t99\nJ\tA\t99\nK\tA\t99\nL\tA\t99\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --log /dev/null \
    --new_otu_table /dev/stdout | \
    awk '/^A/ {exit $2 == 20 ? 0 : 1}' && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

# case: ID
DESCRIPTION="mumu silently removes quotes from OTU ids in OTU table (no quotes)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2> /dev/null
grep -Eq "^A[[:space:]]" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

# case: "ID"
DESCRIPTION="mumu silently removes quotes from OTU ids in OTU table (quoted ID)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\n\"A\"\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2> /dev/null
grep -Eq "^A[[:space:]]" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

# case: "longID"
DESCRIPTION="mumu silently removes quotes from OTU ids in OTU table (quoted long ID)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\n\"AAAAAAAAAAAAAAAAAAAAAAAAAAAA\"\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2> /dev/null
grep -Eq "^AAAAAAAAAAAAAAAAAAAAAAAAAAAA[[:space:]]" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

# case: "ID
DESCRIPTION="mumu silently removes quotes from OTU ids in OTU table (left quoted ID)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\n\"A\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2> /dev/null
grep -Eq "^A[[:space:]]" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

# case: ID"
DESCRIPTION="mumu silently removes quotes from OTU ids in OTU table (right quoted ID)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\"\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2> /dev/null
grep -Eq "^A[[:space:]]" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

# case: ""ID""
DESCRIPTION="mumu silently removes one layer of terminal quotes from OTU ids in OTU table (not recursive)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\n\"\"A\"\"\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2> /dev/null
grep -Eq "^\"A\"[[:space:]]" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## aim for maximal flexibility for users (revisit if there are complains or confusion)
DESCRIPTION="mumu accepts empty OTU ids in OTU table"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\n\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2> /dev/null
grep -Eq "^[[:space:]]" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu accepts empty OTU ids in OTU table (quoted empty string)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\n\"\"\t2\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2> /dev/null
grep -Eq "^[[:space:]]" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"


## --------------------------------------------------------------------- legacy

DESCRIPTION="mumu accepts an optional parameter named legacy"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log /dev/null \
    --legacy > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

# lulu rejects any match where one or more samples have no parent
# presence. A parent missing in one sample means that the
# 'minimum_ratio' value will be zero, which will lead to rejection and
# makes the 'minimum_relative_cooccurrence' option ineffective (unless
# using 'minimum_ratio_type = avg')
DESCRIPTION="mumu --legacy does not allow a parent to be missing in some samples"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs" ; printf "\t%s" s{01..22} ; printf "\n"
                  printf "A\t0" ; printf "\t9%.0s" {1..21} ; printf "\n"
                  printf "B" ; printf "\t1%.0s" {1..21} ; printf "\t0\n") \
    --match_list <(printf "B\tA\t99.0\n") \
    --legacy \
    --log /dev/null \
    --new_otu_table "${LOG}" > /dev/null
awk 'END {exit NR == 3 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# lulu rejects similarity values equal to the set threshold (84.0 by default)
DESCRIPTION="mumu --legacy rejects similarity values equal to the set threshold"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\n"
                  printf "A\t9\n"
                  printf "B\t1\n") \
    --match_list <(printf "B\tA\t84.0\n") \
    --legacy \
    --log /dev/null \
    --new_otu_table "${LOG}" > /dev/null 2>&1
awk 'END {exit $2 == 1 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# lulu also rejects when similarity equals a custom minimum_match threshold
DESCRIPTION="mumu --legacy rejects similarity equal to a custom minimum_match threshold"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\n"
                  printf "A\t9\n"
                  printf "B\t1\n") \
    --match_list <(printf "B\tA\t90.0\n") \
    --legacy \
    --minimum_match 90.0 \
    --log /dev/null \
    --new_otu_table "${LOG}" > /dev/null 2>&1
awk 'END {exit NR == 3 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# the --legacy epsilon bump of minimum_match (to emulate lulu's "exclude
# values <= threshold") must be applied after the [50, 100] range check,
# so a user value of 100 is accepted (it then merges nothing)
DESCRIPTION="mumu --legacy accepts --minimum_match 100 (merges nothing)"
NEW_OTU_TABLE=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\n"
                  printf "A\t9\n"
                  printf "B\t1\n") \
    --match_list <(printf "B\tA\t100.0\n") \
    --legacy \
    --minimum_match 100.0 \
    --log /dev/null \
    --new_otu_table "${NEW_OTU_TABLE}" > /dev/null 2>&1 && \
    awk 'END {exit NR == 3 ? 0 : 1}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${NEW_OTU_TABLE}"

# lulu orders potential parents by decreasing spread (incidence),
# and then by decreasing total abundance, and then by input order
#
# different spread: A > B, and A before B -> merge with A
DESCRIPTION="mumu --legacy sorts by decreasing spread (A > B, and A before B)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t4\t4\n"
                  printf "B\t8\t0\n"
                  printf "C\t1\t0\n") \
    --match_list <(printf "C\tA\t99.0\n"
                   printf "C\tB\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "A" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# different spread: A > B, and B before A -> merge with A
DESCRIPTION="mumu --legacy sorts by decreasing spread (A > B, and B before A)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t4\t4\n"
                  printf "B\t8\t0\n"
                  printf "C\t1\t0\n") \
    --match_list <(printf "C\tB\t99.0\n"
                   printf "C\tA\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "A" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# different spread: A < B, and A before B -> merge with B
DESCRIPTION="mumu --legacy sorts by decreasing spread (A < B, and A before B)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t8\t0\n"
                  printf "B\t4\t4\n"
                  printf "C\t1\t0\n") \
    --match_list <(printf "C\tA\t99.0\n"
                   printf "C\tB\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "B" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# different spread: A < B, and B before A -> merge with B
DESCRIPTION="mumu --legacy sorts by decreasing spread (A < B, and B before A)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t8\t0\n"
                  printf "B\t4\t4\n"
                  printf "C\t1\t0\n") \
    --match_list <(printf "C\tB\t99.0\n"
                   printf "C\tA\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "B" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# same spread, different total abundance: A > B, and A before B -> merge with A
DESCRIPTION="mumu --legacy sorts by decreasing total abundance (A > B, and A before B)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t4\t5\n"
                  printf "B\t4\t4\n"
                  printf "C\t1\t1\n") \
    --match_list <(printf "C\tA\t99.0\n"
                   printf "C\tB\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "A" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# same spread, different total abundance: A > B, and B before A -> merge with A
DESCRIPTION="mumu --legacy sorts by decreasing total abundance (A > B, and B before A)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t4\t5\n"
                  printf "B\t4\t4\n"
                  printf "C\t1\t1\n") \
    --match_list <(printf "C\tB\t99.0\n"
                   printf "C\tA\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "A" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# same spread, different total abundance: A < B, and A before B -> merge with B
DESCRIPTION="mumu --legacy sorts by decreasing total abundance (A < B, and A before B)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t4\t4\n"
                  printf "B\t4\t5\n"
                  printf "C\t1\t1\n") \
    --match_list <(printf "C\tA\t99.0\n"
                   printf "C\tB\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "B" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# same spread, different total abundance: A < B, and B before A -> merge with B
DESCRIPTION="mumu --legacy sorts by decreasing total abundance (A < B, and B before A)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t4\t4\n"
                  printf "B\t4\t5\n"
                  printf "C\t1\t1\n") \
    --match_list <(printf "C\tB\t99.0\n"
                   printf "C\tA\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "B" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# now the imput order of parents (OTUs) matters
# same spread, same total abundance, different input order: A < B (A before B) -> merge with A
DESCRIPTION="mumu --legacy preserves OTU input order (A < B, A before B)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t4\t4\n"
                  printf "B\t4\t4\n"
                  printf "C\t1\t1\n") \
    --match_list <(printf "C\tA\t99.0\n"
                   printf "C\tB\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "A" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# same spread, same total abundance, different input order: A < B (A before B) -> merge with A
DESCRIPTION="mumu --legacy preserves OTU input order, not match input order (A < B, A before B)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "A\t4\t4\n"
                  printf "B\t4\t4\n"
                  printf "C\t1\t1\n") \
    --match_list <(printf "C\tB\t99.0\n"
                   printf "C\tA\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "A" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# same spread, same total abundance, different input order: A > B (B before A) -> merge with B
DESCRIPTION="mumu --legacy preserves OTU input order (A > B, B before A)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "B\t4\t4\n"
                  printf "A\t4\t4\n"
                  printf "C\t1\t1\n") \
    --match_list <(printf "C\tB\t99.0\n"
                   printf "C\tA\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "B" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

# same spread, same total abundance, different input order: A > B (B before A) -> merge with B
DESCRIPTION="mumu --legacy preserves OTU input order, not match input order (A > B, B before A)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\ts2\n"
                  printf "B\t4\t4\n"
                  printf "A\t4\t4\n"
                  printf "C\t1\t1\n") \
    --match_list <(printf "C\tA\t99.0\n"
                   printf "C\tB\t99.0\n") \
    --legacy \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit $2 == "B" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG


#*****************************************************************************#
#                                                                             #
#                               Functionality                                 #
#                                                                             #
#*****************************************************************************#

## Print a header
SECTION_NAME="mumu: functionality tests"
LINE=$(printf '%.0s-' {1..76})
printf "# %s %s\n" "${LINE:${#SECTION_NAME}}" "${SECTION_NAME}"

## mumu accepts empty input files
DESCRIPTION="mumu accepts empty input files"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu accepts empty input files and creates empty output files (OTU table)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
[[ -e "${NEW_OTU_TABLE}" ]] && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu accepts empty input files and creates empty output files (log file)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
[[ -e "${LOG}" ]] && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu warns if an OTU table is empty or has only one column
DESCRIPTION="mumu warns if OTU table contains no sample (zero or one column)"
"${MUMU}" \
    --otu_table <(printf "otu\nASV1\n") \
    --match_list <(printf "ASV1\tASV2\t96.8\n") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 | \
    grep -qw "Warning: OTU table should have at least one sample" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

# true-positive
DESCRIPTION="mumu warns if an OTU table header contains a comma (csv)"
"${MUMU}" \
    --otu_table <(printf "OTUs,s1\nA,1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 | \
    grep -qw "Warning: .*comma.*" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

# mix
DESCRIPTION="mumu warns if an OTU table header contains a comma (tsv with comma in sample name)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1,\nA\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 | \
    grep -qw "Warning: .*comma.*" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

# true-negative
DESCRIPTION="mumu does not warn about csv if an OTU table header contains no comma"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 | \
    grep -qw "Warning: .*comma.*" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu does not warn about csv if an OTU name contains a comma"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA,\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null 2>&1 | \
    grep -qw "Warning: .*comma.*" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

DESCRIPTION="mumu accepts non-ascii chars in OTU name"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\né\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2>&1 | \
    grep -qw "^é" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu accepts non-ascii chars in match list"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1\né\t1\n") \
    --match_list <(printf "é\tA\t99.0\n") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2>&1 | \
    grep -qw "^é" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu accepts non-ascii chars in match list (merge)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\né\t9\nA\t1\n") \
    --match_list <(printf "A\té\t99.0\n") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2>&1 | \
    grep -Eqw "é[[:blank:]]10" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

## mumu accepts input with a single OTU (empty match list)
DESCRIPTION="mumu accepts input with a single OTU (empty match list)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu accepts input with a single OTU (output to new OTU table)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
diff --brief "${OTU_TABLE}" "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu accepts input with a single OTU (no log entry)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'END {exit NR > 1 ? 0 : 1}' "${LOG}" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu accepts duplicated sample names"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts1\ts1\nA\t1\t5\t10\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## sample names are not relevant (can be empty, or identical)
DESCRIPTION="mumu accepts empty sample names in the OTU table"
"${MUMU}" \
    --otu_table <(printf "OTU\t\t\nA\t1\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

## first column name is not relevant (can be empty)
DESCRIPTION="mumu accepts a empty first cell in the OTU table"
"${MUMU}" \
    --otu_table <(printf "\ts1\nA\t1\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/null \
    --log /dev/null > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

DESCRIPTION="mumu stops with an error if an OTU name appears more than once"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t1\nA\t10\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1 && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## sample column order in the output must match the input
DESCRIPTION="mumu preserves sample column order from the input OTU table"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts3\ts1\ts2\nA\t1\t2\t3\n") \
    --match_list <(printf "") \
    --new_otu_table /dev/stdout \
    --log /dev/null 2>/dev/null | \
    awk 'NR == 1 {exit ($2 == "s3" && $3 == "s1" && $4 == "s2") ? 0 : 1}' && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

## toy-example:

# OTUs	s1	s2	s3
# A	1	5	10
# B	0	2	4

# A	B	96.5
# B	A	96.5

## mumu merges OTUs A and B as expected with default parameters
DESCRIPTION="mumu merges OTUs A and B as expected with default parameters (output 1 OTU)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'END {exit NR == 2 ? 0 : 1}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## mumu match orientation matters (good orientation, merge)
DESCRIPTION="mumu match orientation matters (A > B, good orientation)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t2\nB\t1\n") \
    --match_list <(printf "B\tA\t99.0\n") \
    --new_otu_table >(awk 'END {exit NR == 2 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") \
    --log /dev/null > /dev/null

## mumu match orientation matters (wrong orientation, no merge)
DESCRIPTION="mumu match orientation matters (A > B, wrong orientation)"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t2\nB\t1\n") \
    --match_list <(printf "A\tB\t99.0\n") \
    --new_otu_table >(awk 'END {exit NR == 3 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") \
    --log /dev/null > /dev/null

DESCRIPTION="mumu merges OTUs A and B as expected with default parameters (one log entry)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'END {exit NR == 2 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## when B merges into A, each sample abundance is added independently:
## A_s1 + B_s1, A_s2 + B_s2, etc.
DESCRIPTION="mumu adds merged abundances per sample column"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\ts2\nA\t10\t10\nB\t3\t2\n" > "${OTU_TABLE}"
printf "B\tA\t99.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk 'NR == 2 {exit ($1 == "A" && $2 == 13 && $3 == 12) ? 0 : 1}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"
unset NEW_OTU_TABLE

# mumu can find the root of chained merges (A <- B <- C)
DESCRIPTION="mumu can find the root of chained merges"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t5\nB\t2\nC\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\nB\tC\t96.5\nC\tB\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null
awk '{if (NR > 1) {exit ($1 == "A" && $2 == 8) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## OTUs with the same abundance are not merged
# A child cannot be as abundant as its parent (to avoid circular linking
# among OTUs of the same abundance).
# expect OTU table with three lines
DESCRIPTION="mumu OTUs with the same abundance are not merged"
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1\nB\t1\n") \
    --match_list <(printf "A\tB\t99.0\nB\tA\t99.0\n") \
    --new_otu_table >(awk ' END {exit NR == 3 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") \
    --log /dev/null > /dev/null

## when all potential matches are between same-abundance OTUs (no merge possible),
## the log contains only the header line and no data entries.
DESCRIPTION="mumu log has only the header when all OTU pairs have equal abundance"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs\ts1\nA\t1\nB\t1\n") \
    --match_list <(printf "A\tB\t99.0\nB\tA\t99.0\n") \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null
awk 'END {exit NR == 1 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${LOG}"
unset LOG

# merged OTUs are sorted by decreasing abundance (B 5 reads, then A with 4 reads)
## input
# OTUs	s1
# A	4
# B	3
# C	2
#
## expect
# OTUs	s1
# B	5
# A	4
#
DESCRIPTION="mumu sorts merged OTUs by decreasing abundance"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t4\nB\t3\nC\t2\n" > "${OTU_TABLE}"
printf "B\tC\t96.5\nC\tB\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null
awk '{if (NR == 2) {exit ($1 == "B" && $2 == 5) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## abundance is the same, spread (B > A)
## input
# OTUs	s1	s2
# A	2	0
# B	1	1
#
## expect
# OTUs	s1	s2
# B	1	1
# A	2	0
#
DESCRIPTION="mumu sorts merged OTUs by decreasing abundance, then by spread (B > A)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t2\t0\nB\t1\t1\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null
awk '{if (NR == 2) {exit ($1 == "B" && $2 == 1 && $3 == 1) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## abundance is the same, spread (A > B)
## input
# OTUs	s1	s2
# A	1	1
# B	2	0
#
## expect
# OTUs	s1	s2
# A	1	1
# B	2	0
#
DESCRIPTION="mumu sorts merged OTUs by decreasing abundance, then by spread (A > B)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t1\t1\nB\t2\t0\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null
awk '{if (NR == 2) {exit ($1 == "A" && $2 == 1 && $3 == 1) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## abundance is the same, spread is the same, ASCIIbetical order
## input
# OTUs	s1
# a	1
# B	1
#
## expect
# OTUs	s1
# B	1
# a	1
#
DESCRIPTION="mumu sorts merged OTUs by decreasing abundance, then by spread, then by ASCIIbetical order ('B' before 'a')"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\na\t1\nB\t1\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null
awk '{if (NR == 3) {exit ($1 == "a" && $2 == 1) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## it is ok to sort a vector containing only one OTU
DESCRIPTION="mumu accepts to sort when there is only one OTU"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t1\n" > "${OTU_TABLE}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## reject match if...
# if ((parameters.minimum_ratio_type == use_minimum_value and
#      stats.smallest_non_null_ratio <= parameters.minimum_ratio)
#     or (parameters.minimum_ratio_type == use_average_value and
#         stats.avg_non_null_ratio <= parameters.minimum_ratio)) {
#
## the second part is never computed with the current tests
#
DESCRIPTION="mumu rejects parent when using 'avg' minimum ratio"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\nA\t3\nB\t2\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/stdout | \
    grep -oq "rejected$" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"

## min and avg ratio types must yield different merge outcomes when per-sample
## ratios vary across samples. Setup: A=(1,8), B=(2,2).
## Ratios (A/B): s1=0.5, s2=4.0. min=0.5, avg=2.25.
## With minimum_ratio=1.0: min type rejects (0.5 <= 1.0), avg type accepts (2.25 > 1.0).
DESCRIPTION="mumu rejects parent when minimum ratio type is 'min' and min ratio is below threshold"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts1\ts2\nA\t1\t8\nB\t2\t2\n" > "${OTU_TABLE}"
printf "B\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "min" \
    --minimum_ratio 1.0 \
    --new_otu_table >(awk 'END {exit NR == 3 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") \
    --log /dev/null > /dev/null
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu accepts parent when minimum ratio type is 'avg' and avg ratio exceeds threshold (but min does not)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts1\ts2\nA\t1\t8\nB\t2\t2\n" > "${OTU_TABLE}"
printf "B\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.0 \
    --new_otu_table >(awk 'END {exit NR == 2 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") \
    --log /dev/null > /dev/null
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

## when there are several matches, sort them by similarity, abundance, spread, names
#
# C can be linked to A or B (same abundance values, but different similarity values):
# A	C	95
# B	C	98
#
# expect C to be merged with B
# OTUs	s1
# B	4
# A	3
#
DESCRIPTION="mumu sorts matches by decreasing similarities when searching for a parent (input A before B)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\nA\t3\nB\t3\nC\t1\n" > "${OTU_TABLE}"
printf "A\tC\t95.0\nC\tA\t95.0\nB\tC\t98.0\nC\tB\t98.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk '{if (NR == 2) {exit ($1 == "B" && $2 == 4) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"

## when there are several matches, sort them by similarity, abundance, spread, names
#
# C can be linked to A or B (same abundance values, but different similarity values):
# B	C	98
# A	C	95
#
# expect C to be merged with B
# OTUs	s1
# B	4
# A	3
#
DESCRIPTION="mumu sorts matches by decreasing similarities when searching for a parent (input B before A)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\nA\t3\nB\t3\nC\t1\n" > "${OTU_TABLE}"
printf "B\tC\t98.0\nC\tB\t98.0\nA\tC\t95.0\nC\tA\t95.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk '{if (NR == 2) {exit ($1 == "B" && $2 == 4) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"


## when there are several matches, sort them by similarity, abundance, spread, names
#
# C can be linked to A or B (same similarity, different abundance values):
# A	C	98
# B	C	98
#
# expect C to be merged with B
# OTUs	s1
# B	4
# A	3
#
DESCRIPTION="mumu sorts matches by decreasing abundance when searching for a parent (input A before B)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\nA\t2\nB\t3\nC\t1\n" > "${OTU_TABLE}"
printf "A\tC\t98.0\nC\tA\t98.0\nB\tC\t98.0\nC\tB\t98.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk '{if (NR == 2) {exit ($1 == "B" && $2 == 4) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"

## when there are several matches, sort them by similarity, abundance, spread, names
#
# C can be linked to A or B (same similarity, different abundance values):
# B	C	98
# A	C	98
#
# expect C to be merged with B
# OTUs	s1
# B	4
# A	3
#
DESCRIPTION="mumu sorts matches by decreasing abundance when searching for a parent (input B before A)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\nA\t2\nB\t3\nC\t1\n" > "${OTU_TABLE}"
printf "B\tC\t98.0\nC\tB\t98.0\nA\tC\t98.0\nC\tA\t98.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk '{if (NR == 2) {exit ($1 == "B" && $2 == 4) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"

## when there are several matches, sort them by similarity, abundance, spread, names
#
# C can be linked to A or B (same similarity, same abundance value, but different spread):
# A	C	98
# B	C	98
#
# OTUs	s1	s2
# A	3	0
# B	2	1
# C	1	0
#
# expect C to be merged with B
# OTUs	s1	s2
# B	3	1
# A	3	0
#
DESCRIPTION="mumu sorts matches by decreasing spread when searching for a parent (input A before B)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\ts2\nA\t3\t0\nB\t2\t1\nC\t1\t0\n" > "${OTU_TABLE}"
printf "A\tC\t98.0\nC\tA\t98.0\nB\tC\t98.0\nC\tB\t98.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk '{if (NR == 2) {exit ($1 == "B" && $2 == 3 && $3 == 1) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"

## when there are several matches, sort them by similarity, abundance, spread, names
#
# C can be linked to A or B (same similarity, same abundance value, but different spread):
# B	C	98
# A	C	98
#
# OTUs	s1	s2
# A	3	0
# B	2	1
# C	1	0
#
# expect C to be merged with B
# OTUs	s1	s2
# B	3	1
# A	3	0
#
DESCRIPTION="mumu sorts matches by decreasing spread when searching for a parent (input B before A)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\ts2\nA\t3\t0\nB\t2\t1\nC\t1\t0\n" > "${OTU_TABLE}"
printf "B\tC\t98.0\nC\tB\t98.0\nA\tC\t98.0\nC\tA\t98.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk '{if (NR == 2) {exit ($1 == "B" && $2 == 3 && $3 == 1) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"

## when there are several matches, sort them by similarity, abundance, spread, names
#
# C can be linked to a or A (same similarity, same abundance value, same spread):
# a	C	98
# A	C	98
#
# OTUs	s1
# a	3
# A	3
# C	1
#
# expect C to be merged with A
# OTUs	s1
# A	4
# a	3
#
DESCRIPTION="mumu sorts matches by ASCIIbetical order when searching for a parent (input a before A)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\na\t3\nA\t3\nC\t1\n" > "${OTU_TABLE}"
printf "a\tC\t98.0\nC\ta\t98.0\nA\tC\t98.0\nC\tA\t98.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk '{if (NR == 2) {exit ($1 == "A" && $2 == 4) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"

## when there are several matches, sort them by similarity, abundance, spread, names
#
# C can be linked to a or A (same similarity, same abundance value, same spread):
# A	C	98
# a	C	98
#
# OTUs	s1
# a	3
# A	3
# C	1
#
# expect C to be merged with A
# OTUs	s1
# A	4
# a	3
#
DESCRIPTION="mumu sorts matches by ASCIIbetical order when searching for a parent (input A before a)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
printf "OTUs\ts1\na\t3\nA\t3\nC\t1\n" > "${OTU_TABLE}"
printf "A\tC\t98.0\nC\tA\t98.0\na\tC\t98.0\nC\ta\t98.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_ratio_type "avg" \
    --minimum_ratio 1.5 \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log /dev/null > /dev/null
awk '{if (NR == 2) {exit ($1 == "A" && $2 == 4) ? 0 : 1}}' "${NEW_OTU_TABLE}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}"


## ------------------------------------------------------------------- log file

## log file has 18 columns (no merge)
DESCRIPTION="mumu log file header has 18 columns"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'END {exit NF == 18 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"


DESCRIPTION="mumu log file header columns are tab-separated"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'BEGIN {FS = "\t"} END {exit NF == 18 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## log file has 18 columns
DESCRIPTION="mumu log file entries have 18 columns"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'END {exit NF == 18 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log file entry columns are tab-separated"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'BEGIN {FS = "\t"} END {exit NF == 18 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## log column 1 is the name of the query OTU
DESCRIPTION="mumu log column 1 is the name of the query"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $1 == "B" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 2 is the name of the potental parent"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $2 == "A" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 3 is the percentage of similarity"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $3 == "96.50" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 4 is total abundance of the query"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $4 == 6 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 5 is total abundance of the potential parent"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $5 == 16 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 6 is overlap abundance of the query"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $6 == 6 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

## complementary: overlap abundance must differ from total abundance when the
## query OTU is present in samples where the parent is absent.
## B: s1=3 (no A), s2=2, s3=4 -> total=9, overlap (s2+s3)=6
## A: s1=0, s2=5, s3=10        -> total=15
## Without this test, col 6 == col 4 in the base case and the distinction is invisible.
DESCRIPTION="mumu log column 6 is overlap abundance of the query (different from total when query present without parent)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t0\t5\t10\nB\t3\t2\t4\n" > "${OTU_TABLE}"
printf "B\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table /dev/null \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit ($4 == 9 && $6 == 6) ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"

DESCRIPTION="mumu log column 7 is overlap abundance of the potential parent"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $7 == 15 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 8 is the incidence of the query"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $8 == 2 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 9 is the incidence of the potential parent"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $9 == 3 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 10 is the overlap incidence"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\nA\t1\t5\t10\nB\t0\t2\t4\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $10 == 2 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 11 is the minimum ratio value (#1)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t10\nB\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $11 == "10.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 11 is the minimum ratio value (#2)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t10\t0\nB\t0\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $11 == "0.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 12 is the sum of abundance ratios"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t1\t0\nB\t1\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $12 == "1.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 13 is the average value of abundance ratios (integer)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t2\t0\nB\t1\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $13 == 1 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 13 is the average value of abundance ratios (non-integer)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t3\t0\nB\t1\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $13 == "1.50" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 13 is the average value of abundance ratios (non-integer, < 1)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t2\t1\nB\t0\t2\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $13 == "0.50" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 13 is the average value of abundance ratios (= 0.0)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t2\t0\nB\t0\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $13 == "0.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 14 is the minimal non-null abundance ratio"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t1\t0\nB\t1\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $14 == "1.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 15 is the average value of non-null abundance ratios"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t1\t0\nB\t1\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $15 == "1.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 16 is the largest ratio value"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t2\t1\nB\t1\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $16 == "2.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 17 is the relative co-occurrence value"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t2\t1\nB\t1\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $17 == "1.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 18 is the status (accepted)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t2\nB\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $18 == "accepted" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu log column 18 is the status (rejected)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\nA\t2\t1\nB\t1\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $18 == "rejected" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"

DESCRIPTION="mumu orders input OTUs by abundance (B > A)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t1\nB\t2\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit ($1 == "A" && $2 == "B") ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"


## when two OTUs do not overlap, do I get infinite ratios?

# OTUs	s1	s2	s3	s4
# A	9	9	0	0
# B	0	0	5	5

# A	B	96.5
# B	A	96.5

## mumu when there is no overlap, smallest non-null abundance ratio can be null
DESCRIPTION="mumu no overlap: smallest non-null abundance ratio can be null"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\ts4\nA\t9\t9\t0\t0\nB\t0\t0\t5\t5\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $14 == "0.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"


## mumu when there is no overlap, average value of non-null abundance ratios can be null
DESCRIPTION="mumu no overlap: average value of non-null abundance ratios can be null"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\ts4\nA\t9\t9\t0\t0\nB\t0\t0\t5\t5\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $15 == "0.00" ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"


## mumu when there is no overlap, overlap abundance of the query OTU is null
DESCRIPTION="mumu no overlap: query overlap abundance is null"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\ts4\nA\t9\t9\t0\t0\nB\t0\t0\t5\t5\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $6 == 0 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"


## mumu when there is no overlap, overlap abundance of the parent OTU is null
DESCRIPTION="mumu no overlap: parent overlap abundance is null"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\ts2\ts3\ts4\nA\t9\t9\t0\t0\nB\t0\t0\t5\t5\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null 2>&1
awk 'NR > 1 {exit $7 == 0 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"


# mumu: initial = final + accepted
DESCRIPTION="mumu: initial = final + accepted"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
NEW_OTU_TABLE=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t5\nB\t2\nC\t1\n" > "${OTU_TABLE}"
printf "A\tB\t96.5\nB\tA\t96.5\nB\tC\t96.5\nC\tB\t96.5\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table "${NEW_OTU_TABLE}" \
    --log "${LOG}" > /dev/null

accepted=$(grep -c "accepted$" "${LOG}")
final=$(tail -n +2 "${NEW_OTU_TABLE}" | wc -l)
initial=$(tail -n +2 "${OTU_TABLE}" | wc -l)

(( initial == accepted + final )) && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${NEW_OTU_TABLE}" "${LOG}"
unset initial accepted final


## mumu allows parent to be missing in some samples (lulu bug)

# lulu's README states:
# If the number of samples where the 'potential parent' has a positive
# presence is below the minimum_relative_cooccurrence (default 95%,
# meaning that 1 in 20 samples are allowed to have no parent presence),
# the 'potential parent' is rejected.

# In reality, lulu rejects any match where one or more samples have no
# parent presence. A parent missing in one sample means that the
# 'minimum_ratio' value will be zero, which will lead to rejection
# (unless the user sets the 'minimum_ratio' value to zero!?) and makes
# the 'minimum_relative_cooccurrence' option ineffective (unless using
# 'minimum_ratio_type = avg').

# To solve that, the minimum_ratio should be searched among the
# non-null ratio values, not all ratio values.

# Here 'A' is missing from the first sample (and present in one more
# sample so 'A' and 'B' have the same spread). The relative
# cooccurrence is then 20/21 = 0.95238, which is greater than 0.95, the
# default value. With mumu, 'A' is then accepted as the parent of
# 'B'. With lulu, there is no merging (confirmed with a toy-example:
# https://github.com/tobiasgf/lulu/issues/8).

DESCRIPTION="mumu allows parent to be missing in some samples (lulu bug)"
"${MUMU}" \
    --otu_table <(printf "OTUs" ; printf "\t%s" s{01..22} ; printf "\n"
                  printf "A\t0" ; printf "\t9%.0s" {1..21} ; printf "\n"
                  printf "B" ; printf "\t1%.0s" {1..21} ; printf "\t0\n") \
    --match_list <(printf "B\tA\t99.0\n") \
    --log /dev/null \
    --new_otu_table >(awk 'END {exit NR == 2 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") > /dev/null

DESCRIPTION="mumu allows parent to be missing in some samples (average ratio, works with lulu)"
"${MUMU}" \
    --otu_table <(printf "OTUs" ; printf "\t%s" s{01..22} ; printf "\n"
                  printf "A\t0" ; printf "\t9%.0s" {1..21} ; printf "\n"
                  printf "B" ; printf "\t1%.0s" {1..21} ; printf "\t0\n") \
    --match_list <(printf "B\tA\t99.0\n") \
    --minimum_ratio_type "avg" \
    --log /dev/null \
    --new_otu_table >(awk 'END {exit NR == 2 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") > /dev/null

DESCRIPTION="mumu allows parent to be missing in some samples (spread B > A, rejected by lulu)"
LOG=$(mktemp)
"${MUMU}" \
    --otu_table <(printf "OTUs" ; printf "\t%s" s{01..21} ; printf "\n"
                  printf "A\t0" ; printf "\t9%.0s" {1..20} ; printf "\n"
                  printf "B" ; printf "\t1%.0s" {1..21} ; printf "\n") \
    --match_list <(printf "B\tA\t99.0\n") \
    --log /dev/null \
    --new_otu_table "${LOG}" > /dev/null
awk 'END {exit NR == 2 ? 0 : 1}' "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"
rm -rf "${LOG}"
unset LOG

## inspired by https://github.com/tobiasgf/lulu/issues/7
## mumu accepts an empty OTU (no reads)
DESCRIPTION="mumu accepts empty OTUs (no reads)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts1\nA\t0\n" > "${OTU_TABLE}"
printf "" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --log /dev/null \
    --new_otu_table /dev/null > /dev/null 2>&1 && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}"

## mumu accepts an empty OTU (hit, but no reads)
## except no merging, so the output table should have three lines
DESCRIPTION="mumu accepts empty OTUs (hit, but no reads)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t0\n" > "${OTU_TABLE}"
printf "A\tB\t99\nB\tA\t99\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --log "${LOG}" \
    --new_otu_table >(awk 'END {exit NR == 3 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") > /dev/null

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## mumu accepts an empty OTU (hit, but no reads)
## log file should be empty (except header)
DESCRIPTION="mumu accepts empty OTUs (hit, but no reads, no log entry)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t0\n" > "${OTU_TABLE}"
printf "A\tB\t99\nB\tA\t99\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null
awk 'END {exit NR > 1 ? 0 : 1}' "${LOG}" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## mumu accepts empty OTUs (hit, but no reads)
## log file should be empty (except header)
DESCRIPTION="mumu accepts empty OTUs (hit but both empty, no log entry)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t0\nB\t0\n" > "${OTU_TABLE}"
printf "A\tB\t99\nB\tA\t99\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null
awk 'END {exit NR > 1 ? 0 : 1}' "${LOG}" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## option minimum_match value is used to filter the list of potential parents
DESCRIPTION="mumu minimum_match value is used to filter the list of potential parents (above threshold)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t1\n" > "${OTU_TABLE}"
printf "B\tA\t99.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null 2>&1

grep -q "accepted" "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## option minimum_match value is used to filter the list of potential parents
DESCRIPTION="mumu minimum_match value is used to filter the list of potential parents (below threshold)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t1\n" > "${OTU_TABLE}"
printf "B\tA\t50.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null 2>&1

grep -q "accepted" "${LOG}" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## tighter probe: similarity just below the default threshold (84.0) must be rejected
DESCRIPTION="mumu rejects parent when similarity is just below the default threshold (83.9 < 84.0)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t1\n" > "${OTU_TABLE}"
printf "B\tA\t83.9\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null 2>&1

grep -q "accepted" "${LOG}" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## option minimum_match value is used to filter the list of potential parents
DESCRIPTION="mumu minimum_match value is used to filter the list of potential parents (above changed threshold)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t1\n" > "${OTU_TABLE}"
printf "B\tA\t96.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_match 95.0 \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null 2>&1

grep -q "accepted" "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## option minimum_match value is used to filter the list of potential parents
DESCRIPTION="mumu minimum_match value is used to filter the list of potential parents (below changed threshold)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t1\n" > "${OTU_TABLE}"
printf "B\tA\t94.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_match 95.0 \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null 2>&1

grep -q "accepted" "${LOG}" && \
    failure "${DESCRIPTION}" || \
        success "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## mumu accepts similarity equal to minimum_match (unlike lulu, which rejects equality)
DESCRIPTION="mumu accepts similarity equal to minimum_match (non-legacy, merge expected)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t1\n" > "${OTU_TABLE}"
printf "B\tA\t84.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_match 84.0 \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null 2>&1

grep -q "accepted" "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## similarity at the lowest valid minimum_match (50.0) is accepted when threshold is 50.0
DESCRIPTION="mumu accepts similarity = 50.0 when minimum_match = 50.0 (lower boundary, non-legacy)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
LOG=$(mktemp)
printf "OTUs\ts1\nA\t9\nB\t1\n" > "${OTU_TABLE}"
printf "B\tA\t50.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_match 50.0 \
    --log "${LOG}" \
    --new_otu_table /dev/null > /dev/null 2>&1

grep -q "accepted" "${LOG}" && \
    success "${DESCRIPTION}" || \
        failure "${DESCRIPTION}"

rm -f "${OTU_TABLE}" "${MATCH_LIST}" "${LOG}"


## minimum_relative_cooccurrence functional tests.
## Setup: A absent in s1 and s2, present (9 reads) in s3-s10.
##        B present (1 read) in all 10 samples.
## Both present in 8/10 samples: cooccurrence = 0.80.
## Default threshold (0.95): 0.80 < 0.95 -> parent rejected (no merge).
## Lowered threshold (0.75): 0.80 > 0.75 -> parent accepted (merge).

DESCRIPTION="mumu rejects parent when relative cooccurrence is below the threshold (default 0.95)"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts1\ts2\ts3\ts4\ts5\ts6\ts7\ts8\ts9\ts10\n" > "${OTU_TABLE}"
printf "A\t0\t0\t9\t9\t9\t9\t9\t9\t9\t9\n" >> "${OTU_TABLE}"
printf "B\t1\t1\t1\t1\t1\t1\t1\t1\t1\t1\n" >> "${OTU_TABLE}"
printf "B\tA\t99.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --new_otu_table >(awk 'END {exit NR == 3 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") \
    --log /dev/null > /dev/null
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

DESCRIPTION="mumu accepts parent when relative cooccurrence is above a lowered threshold"
OTU_TABLE=$(mktemp)
MATCH_LIST=$(mktemp)
printf "OTUs\ts1\ts2\ts3\ts4\ts5\ts6\ts7\ts8\ts9\ts10\n" > "${OTU_TABLE}"
printf "A\t0\t0\t9\t9\t9\t9\t9\t9\t9\t9\n" >> "${OTU_TABLE}"
printf "B\t1\t1\t1\t1\t1\t1\t1\t1\t1\t1\n" >> "${OTU_TABLE}"
printf "B\tA\t99.0\n" > "${MATCH_LIST}"
"${MUMU}" \
    --otu_table "${OTU_TABLE}" \
    --match_list "${MATCH_LIST}" \
    --minimum_relative_cooccurrence 0.75 \
    --new_otu_table >(awk 'END {exit NR == 2 ? 0 : 1}' && \
                          success "${DESCRIPTION}" || \
                              failure "${DESCRIPTION}") \
    --log /dev/null > /dev/null
rm -f "${OTU_TABLE}" "${MATCH_LIST}"

exit 0
