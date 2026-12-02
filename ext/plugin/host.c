#include <stdlib.h>
#include <string.h>
#include <mruby.h>
#include <mruby/compile.h>
#include <mruby/string.h>
#include <mruby/variable.h>
#include "prelude.h"

typedef const char *(*hb_host_fn)(const char *request);

static mrb_state *hb_mrb;
static hb_host_fn hb_host;
static char *hb_reply;

static const char *hb_keep(const char *text) {
  free(hb_reply);
  hb_reply = strdup(text ? text : "");
  return hb_reply;
}

static mrb_value hb_module(void) {
  return mrb_obj_value(mrb_module_get(hb_mrb, "Hatchbox"));
}

static const char *hb_failure(void) {
  mrb_value exc = mrb_obj_value(hb_mrb->exc);
  hb_mrb->exc = NULL;
  mrb_value text = mrb_funcall(hb_mrb, hb_module(), "__describe", 1, exc);
  if (hb_mrb->exc || !mrb_string_p(text)) {
    hb_mrb->exc = NULL;
    return hb_keep("the plugin runtime failed in a way it couldn't describe");
  }
  return hb_keep(RSTRING_PTR(text));
}

static mrb_value hb_call_host(mrb_state *mrb, mrb_value self) {
  const char *request;
  mrb_get_args(mrb, "z", &request);
  const char *reply = hb_host(request);
  return mrb_str_new_cstr(mrb, reply ? reply : "{}");
}

int hb_open(hb_host_fn fn) {
  if (hb_mrb) return 0;
  hb_host = fn;
  hb_mrb = mrb_open();
  if (!hb_mrb) return 1;
  struct RClass *hatchbox = mrb_define_module(hb_mrb, "Hatchbox");
  mrb_define_module_function(hb_mrb, hatchbox, "__call", hb_call_host, MRB_ARGS_REQ(1));
  mrb_load_string(hb_mrb, hb_prelude);
  if (hb_mrb->exc) return 2;
  return 0;
}

const char *hb_load(const char *path, const char *source) {
  int arena = mrb_gc_arena_save(hb_mrb);
  mrb_funcall(hb_mrb, hb_module(), "__loading", 1, mrb_str_new_cstr(hb_mrb, path));
  mrbc_context *context = mrbc_context_new(hb_mrb);
  mrbc_filename(hb_mrb, context, path);
  mrb_load_string_cxt(hb_mrb, source, context);
  mrbc_context_free(hb_mrb, context);
  const char *result = hb_mrb->exc ? hb_failure() : hb_keep("");
  if (*result) mrb_funcall(hb_mrb, hb_module(), "__drop", 1, mrb_str_new_cstr(hb_mrb, path));
  hb_mrb->exc = NULL;
  mrb_funcall(hb_mrb, hb_module(), "__loading", 1, mrb_nil_value());
  hb_mrb->exc = NULL;
  mrb_gc_arena_restore(hb_mrb, arena);
  return result;
}

const char *hb_call(const char *request) {
  int arena = mrb_gc_arena_save(hb_mrb);
  mrb_value reply = mrb_funcall(hb_mrb, hb_module(), "__dispatch", 1, mrb_str_new_cstr(hb_mrb, request));
  const char *result;
  if (hb_mrb->exc) {
    const char *problem = hb_failure();
    mrb_value wrapped = mrb_funcall(hb_mrb, hb_module(), "__error_reply", 1, mrb_str_new_cstr(hb_mrb, problem));
    result = (hb_mrb->exc || !mrb_string_p(wrapped)) ? hb_keep("{\"error\":\"the plugin runtime failed\"}") : hb_keep(RSTRING_PTR(wrapped));
    hb_mrb->exc = NULL;
  } else {
    result = mrb_string_p(reply) ? hb_keep(RSTRING_PTR(reply)) : hb_keep("{}");
  }
  mrb_gc_arena_restore(hb_mrb, arena);
  return result;
}
