#include <stdio.h>
#include "meuAlocador.h"
#include <assert.h>

int main (long int argc, char** argv) {
  void *a,*b,*c,*d,*e;

  iniciaAlocador(); 
  imprimeMapa(); // 0
  // 0) estado inicial

  a=(void *) alocaMem(100);
  imprimeMapa(); // 1
  b=(void *) alocaMem(130);
  imprimeMapa(); // 2
  c=(void *) alocaMem(120);
  imprimeMapa(); // 3
  d=(void *) alocaMem(110);
  imprimeMapa(); // 4
  // 1) Espero ver quatro segmentos ocupados

  liberaMem(b);
  imprimeMapa(); // 5
  liberaMem(d);
  imprimeMapa(); // 6
  // 2) Espero ver quatro segmentos alternando
  //    ocupados e livres

  b=(void *) alocaMem(50);
  imprimeMapa(); // 7
  d=(void *) alocaMem(90);
  imprimeMapa(); // 8
  e=(void *) alocaMem(40);
  imprimeMapa(); // 9
  // 3) Deduzam
	
  liberaMem(c);
  imprimeMapa(); // 10
  liberaMem(a);
  imprimeMapa(); // 11
  liberaMem(b);
  imprimeMapa(); // 12
  liberaMem(d);
  imprimeMapa(); // 13
  liberaMem(e);
  imprimeMapa(); // 14
   // 4) volta ao estado inicial

   fflush(stdout);

  finalizaAlocador();
}
