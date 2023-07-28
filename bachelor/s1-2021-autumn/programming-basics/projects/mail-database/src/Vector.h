#pragma once

#include <malloc.h>
#include "Mail.h"

#define MAIL_INIT_CAPACITY 10

typedef struct {
    Mail **mail;
    int capacity;
    int total;
} Vector;

void vector_init(Vector *);

int vector_total(Vector *);

static void vector_resize(Vector *, int);

void vector_add(Vector *, Mail *);

void vector_set(Vector *, int, Mail *);

void *vector_get(Vector *, int);

void vector_delete(Vector *, int);

void vector_free(Vector *);
