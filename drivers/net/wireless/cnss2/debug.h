#define cnss_pr_err(_fmt, ...) pr_err("cnss2: " _fmt, ##__VA_ARGS__)

#undef cnss_pr_dbg
#define cnss_pr_dbg(_fmt, ...) pr_debug("cnss2: " _fmt, ##__VA_ARGS__)
