.macro enter_function
	push %rbp
	mov %rsp, %rbp
.endm

.macro leave_function
	mov %rbp, %rsp
	pop %rbp
	ret
.endm

.set SYS_BRK, 12

.section .data

freed: .quad 0
used: .quad 0
firstBlock: .quad 0
brk: .quad 0

.section .text
.globl iniciaAlocador
.globl finalizaAlocador
.globl liberaMem
.globl alocaMem
.globl imprimeMapa

# void iniciaAlocador()
iniciaAlocador:
	enter_function

	mov $SYS_BRK, %rax
	xor %rdi, %rdi
	syscall

	mov %rax, freed
	mov %rax, firstBlock
	movq $0, used

	mov $SYS_BRK, %rax
	mov $4112, %rdi
	syscall
	mov %rax, brk

	mov freed, %rax
	mov $0, (%rax)
	mov $512, 8(%rax)

	leave_function

# void finalizaAlocador()
finalizaAlocador:
	enter_function

	mov $SYS_BRK, %rax
	mov firstBlock, %rdi
	syscall

	leave_function

# void* alocaMem(int num_bytes)
alocaMem:
	enter_function

	mov %rdi, %rdx
	mov freed, %rdi
	lea freed, %rsi
	call searchBlock

	leave_function

# block* searchBlock(block* this, block* prev, long n)
searchBlock:
	enter_function

	mov 8(%rdi), %rax
	cmp %rdx, %rax
	jl .try_next_block

	call alloc
	leave_function

.try_next_block:
	mov (%rdi), %rax
	test %rax, %rax
	jnz .use_next_block

	mov %rdx, %rdi
	call createBlock
	leave_function

.use_next_block:
	mov %rax, %rdi
	call searchBlock
	leave_function

# block* alloc(block* this, block* prev, long n)
alloc:
	enter_function

	

	leave_function

# block* prev searchMiddle(const block* this, block* prox)
searchMiddle:
	enter_function

	leave_function
