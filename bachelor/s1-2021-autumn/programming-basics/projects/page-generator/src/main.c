#include "changeStyle.h"
#include "createPage.h"

int main() {
    clearFile("styles.css");
    srand(time(NULL));
    getDefStyle();

    int ch;
    bool stop = false;

    while (!stop) {
        printf(
                "=========================\n"
                "1. Edit Page.\n"
                "2. Random Page.\n"
                "3. Random Style.\n"
                "4. Configure Style.\n"
                "5. Get default style.\n"
                "6. Clear Page.\n"
                "0. Exit.\n"
                "=========================\n"
                "Choice:");
        scanf("%d", &ch);

        system("cls");
        switch (ch) {
            case 1:
                configurePage();
                break;
            case 2:
                randPage("Page.temp", "code.txt", 1);
                break;
            case 3:
                randStyle();
                break;
            case 4:
                configureStyle();
                break;
            case 5:
                getDefStyle();
                break;
            case 6:
                clearFile("Code.txt");
                constructCode("Page.temp", "code.txt");
                deleteTempFiles();
                break;
            case 0:
                stop = true;
                break;
            default:
                printf("Wrong input\n");
                break;
        }
    }

    return 0;
}
