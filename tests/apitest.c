/* Exercise the public API through the same libraries as a CP/M-86 application. */
#include <stdio.h>
#include "menu.h"

static const menu_entry_t entries[] = {{"One", 10}, {"Two", 20}};
static menu_def_t def = {"Test", entries, 2, MENU_ALLOW_CANCEL, 14, 14};

#define CHECK(expr) if (!(expr)) { printf("FAIL: %s\n", #expr); return 1; }

int main(void)
{
    menu_t first, second;

    CHECK(menu_init(&first, &def) == 0);
    CHECK(menu_init(&second, &def) == 0);
    CHECK(menu_select(&first, 1) == 0);
    CHECK(menu_select(&first, 2) == MENU_ERROR);
    menu_close(&first);
    CHECK(menu_choose(&first) == MENU_ERROR);
    CHECK(menu_select(&second, 0) == 0);
    def.count = 0;
    CHECK(menu_init(&second, &def) == MENU_ERROR);
    CHECK(menu_select(&second, 0) == MENU_ERROR);
    def.count = 16;
    CHECK(menu_init(&first, &def) == MENU_ERROR);
    def.count = 2;
    def.title_color = 16;
    CHECK(menu_init(&first, &def) == MENU_ERROR);
    menu_close(&second);
    puts("PASS menu API");
    return 0;
}
