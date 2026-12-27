/*
 * libgtk4-live-css.so — Tiny zero-GTK-dependency LD_PRELOAD shim that watches
 * $XDG_CONFIG_HOME/gtk-4.0/gtk.css and hot-reloads it in running GTK 4 /
 * libadwaita applications (C, Rust, Python/PyGObject, GJS — e.g. Nautilus)
 * without patching Arch's system gtk4 package.
 *
 * Links ONLY against -ldl so non-GTK binaries never load libgtk-4.
 * GTK 3 apps pass straight through (detected via RTLD_NOLOAD check on libgtk-4.so.1).
 *
 * Environment flags:
 *   GTK_LIVE_CSS_DISABLE=1  Disable the watcher for a process.
 *   GTK_LIVE_CSS_DEBUG=1    Log attach/reload events to stderr.
 */

#define _GNU_SOURCE

#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum {
    LIVE_CSS_PRIORITY        = 801, /* GTK_STYLE_PROVIDER_PRIORITY_USER (800) + 1 */
    MONITOR_WATCH_MOVES      = (1 << 3),
    EVENT_CHANGED            = 0,
    EVENT_CHANGES_DONE_HINT  = 1,
    EVENT_DELETED            = 2,
    EVENT_CREATED            = 3,
    EVENT_ATTRIBUTE_CHANGED  = 4,
    EVENT_RENAMED            = 8,
    EVENT_MOVED_IN           = 9,
    DEBOUNCE_MS              = 60,
    G_SOURCE_REMOVE_VAL      = 0,
};

typedef void        (*gtk_window_present_fn)(void *window);
typedef void       *(*gdk_display_get_default_fn)(void);
typedef void       *(*gtk_css_provider_new_fn)(void);
typedef void        (*gtk_css_provider_load_from_path_fn)(void *provider, const char *path);
typedef void        (*gtk_css_provider_load_from_string_fn)(void *provider, const char *str);
typedef void        (*gtk_style_context_add_provider_for_display_fn)(void *display, void *provider, unsigned int priority);
typedef const char *(*g_get_user_config_dir_fn)(void);
typedef char       *(*g_build_filename_fn)(const char *first, ...);
typedef void       *(*g_file_new_for_path_fn)(const char *path);
typedef void       *(*g_file_monitor_directory_fn)(void *file, int flags, void *cancellable, void **error);
typedef char       *(*g_file_get_basename_fn)(void *file);
typedef unsigned long (*g_signal_connect_data_fn)(void *instance, const char *signal, void *handler, void *data, void *destroy, int flags);
typedef unsigned int (*g_idle_add_fn)(int (*fn)(void *), void *data);
typedef unsigned int (*g_timeout_add_fn)(unsigned int interval, int (*fn)(void *), void *data);
typedef int         (*g_source_remove_fn)(unsigned int tag);
typedef void        (*g_free_fn)(void *mem);
typedef void        (*g_object_unref_fn)(void *obj);

static int                                         g_state = 0; /* 0=uninit, 1=ready, -1=disabled/not-gtk4 */
static int                                         g_attached = 0;
static int                                         g_idle_scheduled = 0;
static int                                         g_debug = 0;
static void                                       *g_gtk4_handle = NULL;
static void                                       *g_glib_handle = NULL;
static void                                       *g_gobj_handle = NULL;
static void                                       *g_gio_handle = NULL;
static void                                       *g_provider = NULL;
static void                                       *g_monitor = NULL;
static char                                       *g_css_path = NULL;
static unsigned int                                g_debounce_id = 0;

static gtk_css_provider_load_from_path_fn          p_load_from_path = NULL;
static gtk_css_provider_load_from_string_fn        p_load_from_string = NULL;
static g_file_get_basename_fn                      p_file_get_basename = NULL;
static g_timeout_add_fn                            p_timeout_add = NULL;
static g_source_remove_fn                          p_source_remove = NULL;
static g_free_fn                                   p_free = NULL;

static int is_truthy(const char *val) {
    return val && val[0] != '\0' && strcmp(val, "0") != 0 && strcmp(val, "false") != 0;
}

static void *lookup_sym(void *primary_handle, const char *name) {
    void *sym = NULL;
    if (primary_handle) {
        sym = dlsym(primary_handle, name);
    }
    if (!sym) {
        sym = dlsym(RTLD_DEFAULT, name);
    }
    return sym;
}

static void reload_css_now(void) {
    if (!g_provider || !g_css_path) {
        return;
    }
    if (access(g_css_path, R_OK) == 0) {
        p_load_from_path(g_provider, g_css_path);
        if (g_debug) {
            fprintf(stderr, "[gtk4-live-css] reloaded %s\n", g_css_path);
        }
    } else if (p_load_from_string) {
        p_load_from_string(g_provider, "");
        if (g_debug) {
            fprintf(stderr, "[gtk4-live-css] cleared provider (missing %s)\n", g_css_path);
        }
    }
}

static int on_debounce_timeout(void *user_data) {
    (void)user_data;
    g_debounce_id = 0;
    reload_css_now();
    return G_SOURCE_REMOVE_VAL;
}

static int file_is_gtk_css(void *gfile) {
    if (!gfile || !p_file_get_basename || !p_free) {
        return 0;
    }
    char *base = p_file_get_basename(gfile);
    if (!base) {
        return 0;
    }
    int match = (strcmp(base, "gtk.css") == 0);
    p_free(base);
    return match;
}

static void on_dir_changed(void *monitor, void *file, void *other_file, int event_type, void *user_data) {
    (void)monitor;
    (void)user_data;

    switch (event_type) {
        case EVENT_CHANGED:
        case EVENT_CHANGES_DONE_HINT:
        case EVENT_DELETED:
        case EVENT_CREATED:
        case EVENT_ATTRIBUTE_CHANGED:
        case EVENT_RENAMED:
        case EVENT_MOVED_IN:
            break;
        default:
            return;
    }

    if (!file_is_gtk_css(file) && !file_is_gtk_css(other_file)) {
        return;
    }

    if (g_debounce_id != 0 && p_source_remove) {
        p_source_remove(g_debounce_id);
        g_debounce_id = 0;
    }
    if (p_timeout_add) {
        g_debounce_id = p_timeout_add(DEBOUNCE_MS, on_debounce_timeout, NULL);
    } else {
        reload_css_now();
    }
}

static void attach_watcher_now(void) {
    if (g_attached || !g_gtk4_handle) {
        return;
    }

    gdk_display_get_default_fn p_get_display =
        (gdk_display_get_default_fn)lookup_sym(g_gtk4_handle, "gdk_display_get_default");
    if (!p_get_display) {
        return;
    }

    void *display = p_get_display();
    if (!display) {
        return;
    }

    g_attached = 1;

    gtk_style_context_add_provider_for_display_fn p_add_provider =
        (gtk_style_context_add_provider_for_display_fn)lookup_sym(g_gtk4_handle, "gtk_style_context_add_provider_for_display");
    gtk_css_provider_new_fn p_provider_new =
        (gtk_css_provider_new_fn)dlsym(g_gtk4_handle, "gtk_css_provider_new");
    p_load_from_path =
        (gtk_css_provider_load_from_path_fn)lookup_sym(g_gtk4_handle, "gtk_css_provider_load_from_path");
    p_load_from_string =
        (gtk_css_provider_load_from_string_fn)lookup_sym(g_gtk4_handle, "gtk_css_provider_load_from_string");

    g_get_user_config_dir_fn p_config_dir =
        (g_get_user_config_dir_fn)lookup_sym(g_glib_handle, "g_get_user_config_dir");
    g_build_filename_fn p_build_filename =
        (g_build_filename_fn)lookup_sym(g_glib_handle, "g_build_filename");
    g_file_new_for_path_fn p_file_new =
        (g_file_new_for_path_fn)lookup_sym(g_gio_handle, "g_file_new_for_path");
    g_file_monitor_directory_fn p_monitor_dir =
        (g_file_monitor_directory_fn)lookup_sym(g_gio_handle, "g_file_monitor_directory");
    p_file_get_basename =
        (g_file_get_basename_fn)lookup_sym(g_gio_handle, "g_file_get_basename");
    g_signal_connect_data_fn p_signal_connect =
        (g_signal_connect_data_fn)lookup_sym(g_gobj_handle, "g_signal_connect_data");
    p_timeout_add =
        (g_timeout_add_fn)lookup_sym(g_glib_handle, "g_timeout_add");
    p_source_remove =
        (g_source_remove_fn)lookup_sym(g_glib_handle, "g_source_remove");
    p_free =
        (g_free_fn)lookup_sym(g_glib_handle, "g_free");
    g_object_unref_fn p_unref =
        (g_object_unref_fn)lookup_sym(g_gobj_handle, "g_object_unref");

    if (!p_add_provider || !p_provider_new || !p_load_from_path || !p_config_dir || !p_build_filename ||
        !p_file_new || !p_monitor_dir || !p_signal_connect || !p_free || !p_unref) {
        return;
    }

    const char *cfg_root = p_config_dir();
    if (!cfg_root) {
        return;
    }

    char *dir_path = p_build_filename(cfg_root, "gtk-4.0", (char *)NULL);
    g_css_path     = p_build_filename(cfg_root, "gtk-4.0", "gtk.css", (char *)NULL);
    if (!dir_path || !g_css_path) {
        if (dir_path) p_free(dir_path);
        if (g_css_path) {
            p_free(g_css_path);
            g_css_path = NULL;
        }
        return;
    }

    g_provider = p_provider_new();
    if (!g_provider) {
        p_free(dir_path);
        p_free(g_css_path);
        g_css_path = NULL;
        return;
    }

    /* Load immediately so D-Bus services that booted before a theme switch stay current. */
    reload_css_now();
    p_add_provider(display, g_provider, LIVE_CSS_PRIORITY);

    void *gdir = p_file_new(dir_path);
    p_free(dir_path);
    if (!gdir) {
        p_free(g_css_path);
        g_css_path = NULL;
        return;
    }

    g_monitor = p_monitor_dir(gdir, MONITOR_WATCH_MOVES, NULL, NULL);
    p_unref(gdir);
    if (!g_monitor) {
        p_free(g_css_path);
        g_css_path = NULL;
        return;
    }

    p_signal_connect(g_monitor, "changed", (void *)on_dir_changed, NULL, NULL, 0);
    if (g_debug) {
        fprintf(stderr, "[gtk4-live-css] watching %s (priority=%d)\n", g_css_path, LIVE_CSS_PRIORITY);
    }
}

static int attach_on_idle(void *user_data) {
    (void)user_data;
    g_idle_scheduled = 0;
    attach_watcher_now();
    return G_SOURCE_REMOVE_VAL;
}

static void maybe_init(int allow_immediate) {
    if (g_state < 0 || g_attached) {
        return;
    }

    if (g_state == 0) {
        if (is_truthy(getenv("GTK_LIVE_CSS_DISABLE"))) {
            g_state = -1;
            return;
        }
        g_debug = is_truthy(getenv("GTK_LIVE_CSS_DEBUG"));

        /* RTLD_NOLOAD never loads GTK 4 into non-GTK / GTK 3 processes, and also
         * finds libgtk-4.so.1 when PyGObject/GJS loaded it with RTLD_LOCAL. */
        g_gtk4_handle = dlopen("libgtk-4.so.1", RTLD_LAZY | RTLD_NOLOAD);
        if (!g_gtk4_handle) {
            g_state = -1;
            return;
        }
        g_glib_handle = dlopen("libglib-2.0.so.0", RTLD_LAZY | RTLD_NOLOAD);
        g_gobj_handle = dlopen("libgobject-2.0.so.0", RTLD_LAZY | RTLD_NOLOAD);
        g_gio_handle  = dlopen("libgio-2.0.so.0", RTLD_LAZY | RTLD_NOLOAD);
        g_state = 1;
    }

    if (allow_immediate) {
        attach_watcher_now();
    }
    if (!g_attached && !g_idle_scheduled) {
        g_idle_add_fn p_idle_add = (g_idle_add_fn)lookup_sym(g_glib_handle, "g_idle_add");
        if (p_idle_add) {
            g_idle_scheduled = 1;
            p_idle_add(attach_on_idle, NULL);
        }
    }
}

void gtk_window_present(void *window) {
    static gtk_window_present_fn real_present = NULL;
    if (!real_present) {
        real_present = (gtk_window_present_fn)dlsym(RTLD_NEXT, "gtk_window_present");
    }
    if (real_present) {
        real_present(window);
    }
    maybe_init(1);
}

void *gtk_css_provider_new(void) {
    static gtk_css_provider_new_fn real_new = NULL;
    if (!real_new) {
        real_new = (gtk_css_provider_new_fn)dlsym(RTLD_NEXT, "gtk_css_provider_new");
    }
    void *res = real_new ? real_new() : NULL;
    maybe_init(0);
    return res;
}
