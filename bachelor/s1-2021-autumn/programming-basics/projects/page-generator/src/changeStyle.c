#include "changeStyle.h"

void getDefStyle() {
    FILE *def = fopen("../temp/defStyles.css", "r");
    FILE *styles = fopen("../temp/styles.css", "w");

    char line[MAX_TEXT_SIZE];
    while (fgets(line, sizeof(line), def)) {
        fprintf(styles, "%s", line);
    }
    fclose(def);
    fclose(styles);
}

void changeStyle(FILE *styles, char *format) {
    char color[MAX_TEXT_SIZE];
    char font[MAX_TEXT_SIZE];
    char size[MAX_TEXT_SIZE];

    getInput("Color:", color);
    getInput("Font:", font);
    getInput("Size(in %):", size);

    fprintf(styles,
            "h%s {\n"
            "color: %s;\n"
            "font-family: %s;\n"
            "font-size \"%s\";\n"
            "}\n",
            format, color, font, size);
    constructCode("Page.temp", "code.txt");
}

void configureStyle() {
    FILE *styles = fopen("styles.css", "a");

    int ch;
    bool stop = false;
    char format[MAX_TEXT_SIZE];
    while (!stop) {
        printf(
                "=========================\n"
                "1. Change Header.\n"
                "2. Change Paragraph.\n"
                "0. Exit.\n"
                "=========================\n"
                "Choice:"
        );
        scanf("%d", &ch);
        system("cls");
        switch (ch) {
            case 1:
                getInput("Format (1-6):", format);
                changeStyle(styles, format);
                break;
            case 2:
                changeStyle(styles, "p");
                break;
            case 0:
                stop = true;
                break;
            default:
                printf("Wrong input\n");
                break;
        }
    }
    fclose(styles);
}
