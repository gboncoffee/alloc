avalia: avalia.o meuAlocador.o
	gcc -o $@ -no-pie $^

avalia.o: avalia.c meuAlocador.h
	gcc -o $@ -no-pie -c $<

meuAlocador.o: meuAlocador.asm
	as -g -o $@ $^

clean:
	rm exemplo exemplo.o meuAlocador.o
