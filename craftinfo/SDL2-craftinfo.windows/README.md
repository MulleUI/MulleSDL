# SDL2-craftinfo

Craftinfo for mulle-sde to build [SDL2](//github.com/<|GITHUB_USER|>/SDL2)

``` bash
mulle-sde dependency add --github <|GITHUB_USER|> SDL2
mulle-sde dependency mark SDL2 singlephase
# mulle-sde dependency set SDL2 aliases SDL2-other
# mulle-sde dependency set SDL2 include SDL2-other.h
# mulle-sde environment --global set MULLE_CRAFT_USE_SCRIPTS SDL2-build
```

## Tips

* If you want to define `CFLAGS` use `definition/set/append/CFLAGS` instead of `definition/set/CFLAGS` so that you can still add flags with the environment variable `CFLAGS`. Or use `mulle-sde dependency craftinfo  set --append SDL2 CFLAGS "-DX=0`
* use `CPPFLAGS` instead of `CFLAGS` to match C++, C and Objective-C
* you can use `definition/set/append0` to append a string without an intervening space
* you can use `definition/set/remove` to remove a definition
