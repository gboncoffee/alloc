avalia: avalia.o meuAlocador.o
	gcc -g -o $@ -no-pie $^

avalia.o: avalia.c meuAlocador.h
	gcc -g -o $@ -no-pie -c $<

meuAlocador.o: meuAlocador.asm
	as -g -o $@ $^

clean:
	rm exemplo exemplo.o meuAlocador.o
