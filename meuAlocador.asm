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

	# Get current brk.
	mov $SYS_BRK, %rax
	xor %rdi, %rdi
	syscall

	# Save original brk and init pointers.
	mov %rax, freed
	mov %rax, firstBlock
	movq $0, used

	# Allocate a bunch of memory.
	mov $SYS_BRK, %rax
	mov $4112, %rdi
	syscall
	mov %rax, brk

	# Init first free block.
	mov freed, %rax
	movq $0, (%rax)
	movq $512, 8(%rax)

	leave_function_stackless

# void finalizaAlocador()
finalizaAlocador:
	enter_function

	# Restore original program break.
	mov $SYS_BRK, %rax
	mov firstBlock, %rdi
	syscall

	leave_function_stackless

# void* alocaMem(int num_bytes)
alocaMem:
	enter_function

	# Get the amount in quadwords.
	mov %rdi, %rdx
	add $7, %rdx
	shr $3, %rdx

	# Find a usable block and alloc it.
	mov freed, %rdi
	lea freed, %rsi
	call searchBlockAndAlloc

	leave_function_stackless

# block* searchBlockAndAlloc(block* this, block* prev, long n)
searchBlockAndAlloc:
	enter_function

	# If the block suits, use it.
	mov 8(%rdi), %rax
	cmp %rdx, %rax
	jl .try_next_block

	call alloc

	leave_function_stackless
.try_next_block:
	# If the block is the last, creates a new one in the end.
	mov (%rdi), %rax
	test %rax, %rax
	jnz .use_next_block

	mov %rdx, %rdi
	call createBlockAtEnd

	leave_function_stackless
.use_next_block:
	mov %rax, %rdi
	call searchBlock

	leave_function_stackless

# block* alloc(block* this, block* prev, long n)
alloc:
	enter_function

	# Check if needs to create a new block or the entirety will be alloced.
	mov %rdx, %rcx
	add $3, %rcx
	mov 8(%rdi), %r8
	cmp %r8, %rcx
	jl .after_new_block

	# Get the pointer to the new block.
	shl $3, %r8
	add %rdx, %r8
	sub $8, %r8

	# TODO.

	mov (%rdi), %r9
	mov %r9, (%r8)
	mov %rdx
.after_new_block:
	call searchPrev

	leave_function

# block* searchPrev(block* this, block* tree)
searchPrev:
	enter_function

	# Recursive search.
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

# block* createBlockAtEnd(long n)
createBlockAtEnd:
	enter_function

	# Save old %rbx.
	push %rbx
	push %r12

	# Save n in %rbx.
	mov %rdi, %rbx

	# Get the last used block to update it. Save it in %r12.
	lea used, %rdi
	call getLastBlock
	mov %rax, %r12

	# Update the pointer.
	mov brk, %rax
	mov %rax, (%r12)

	# Alloc n+2 more words.
	mov $SYS_BRK, %rax
	mov %rbx, %rdi
	shl $3, %rdi
	add $16, %rdi
	syscall

	# Properly set the block.
	mov %rax, brk
	mov %rax, (%r12)
	mov $0, (%rax)
	mov %rbx, 8(%rax)

	# Restore %rbx and %r12.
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

# int liberaMem(void* bloco);
liberaMem:
	enter_function

	leave_function_stackless
