.section .note.GNU-stack

.macro enter_function
	push %rbp
	mov %rsp, %rbp
.endm

.macro leave_function
	mov %rbp, %rsp
	pop %rbp
	ret
.endm

.macro leave_function_stackless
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
	movq $0, (%rax)
	movq $512, 8(%rax)

	leave_function_stackless

# void finalizaAlocador()
finalizaAlocador:
	enter_function

	mov $SYS_BRK, %rax
	mov firstBlock, %rdi
	syscall

	leave_function_stackless

# void* alocaMem(int num_bytes)
alocaMem:
	enter_function

	mov %rdi, %rdx
	mov freed, %rdi
	lea freed, %rsi
	call searchBlock

	leave_function_stackless

# block* searchBlock(block* this, block* prev, long n)
searchBlock:
	enter_function

	mov 8(%rdi), %rax
	cmp %rdx, %rax
	jl .try_next_block

	call alloc
	leave_function_stackless

.try_next_block:
	mov (%rdi), %rax
	test %rax, %rax
	jnz .use_next_block

	mov %rdx, %rdi
	call createBlock
	leave_function_stackless

.use_next_block:
	mov %rax, %rdi
	call searchBlock
	leave_function_stackless

# block* alloc(block* this, block* prev, long n)
alloc:
	enter_function

	sub $16, %rsp
	mov %rbx, -8(%rbp)

	mov %rdi, %rbx

	mov (%rdi), %rax
	mov %rax, (%rsi)

	mov $used, %rsi
	call searchPrev
	mov (%rax), %rdx
	mov %rdx, (%rbx)
	mov %rbx, (%rax)

	mov -8(%rbp), %rbx

	leave_function

# block* searchPrev(block* this, block* tree)
searchPrev:
	enter_function

	mov (%rsi), %rax
	test %rax, %rax
	jnz .not_null
	mov %rsi, %rax
	leave_function_stackless

.not_null:
	cmp %rdi, %rax
	jl .test_next
	mov %rsi, %rax
	leave_function_stackless

.test_next:
	mov %rax, %rsi
	call searchPrev

	leave_function_stackless

# block* createBlock(long n)
createBlock:
	enter_function

	push %rbx
	push %r12

	mov %rdi, %rbx

	mov $used, %rdi
	call getLastBlock
	mov 8(%rax), %rsi
	mov %rax, %r12

	mov %rbx, %rdx
	sub %rsi, %rdx
	cmp $0, %rdx
	jge .after_brk
	mov %rdx, %rdi
	shl $3, %rdi
	mov $SYS_BRK, %rax
	syscall
	mov %rax, brk
.after_brk:
	mov 8(%rax), %rsi
	mov %rax, %rdi
	shl $3, %rsi
	add %rdi, %rsi
	mov %rsi, (%rax)
	mov %rbx, 8(%rsi)
	mov $0, (%rsi)
	mov %rsi, %rax

	pop %r12
	pop %rbx

	leave_function

# block* getLastBlock(block* tree)
getLastBlock:
	enter_function

	test %rdi, %rdi
	jnz .next
	mov %rdi, %rax
	leave_function_stackless
.next:
	mov (%rdi), %rdi
	call getLastBLock
	leave_function_stackless
