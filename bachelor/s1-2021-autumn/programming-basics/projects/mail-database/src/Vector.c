#include "Vector.h"

void vector_init(Vector *vector) {
    vector->capacity = MAIL_INIT_CAPACITY;
    vector->total = 0;
    vector->mail = (Mail **) malloc(sizeof(Mail *) * vector->capacity);
}

int vector_total(Vector *vector) {
    return vector->total;
}

static void vector_resize(Vector *vector, int capacity) {
    Mail **items = realloc(vector->mail, sizeof(Mail *) * capacity);
    if (items) {
        vector->mail = items;
        vector->capacity = capacity;
    }
}

void vector_add(Vector *vector, Mail *item) {
    if (vector->capacity == vector->total) {
        vector_resize(vector, vector->capacity * 2);
    }
    vector->mail[vector->total++] = item;
}

void vector_set(Vector *vector, int index, Mail *item) {
    if (index >= 0 && index < vector->total) {
        vector->mail[index] = item;
    }
}

void *vector_get(Vector *vector, int index) {
    if (index >= 0 && index < vector->total) {
        return vector->mail[index];
    }
    return NULL;
}

void vector_delete(Vector *vector, int index) {
    if (index < 0 || index >= vector->total) {
        return;
    }

    vector->mail[index] = NULL;

    for (int i = index; i < vector->total - 1; i++) {
        vector->mail[i] = vector->mail[i + 1];
        vector->mail[i + 1] = NULL;
    }

    vector->total--;

    if (vector->total > 0 && vector->total == vector->capacity / 4) {
        vector_resize(vector, vector->capacity / 2);
    }
}

void vector_free(Vector *mail) {
    free(mail->mail);
}

