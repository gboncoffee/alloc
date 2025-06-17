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
	mov %rax, %rdi
	add $96, %rdi
	mov $SYS_BRK, %rax
	syscall
	mov %rax, brk

	# Init first free block.
	mov freed, %rax
	movq $0, (%rax)
	movq $10, 8(%rax)

	leave_function

# void finalizaAlocador()
finalizaAlocador:
	enter_function

	# Restore original program break.
	mov $SYS_BRK, %rax
	mov firstBlock, %rdi
	syscall

	leave_function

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
	xor %rcx, %rcx
	xor %r8, %r8
	call searchBlockAndAlloc

	add $16, %rax

	leave_function

# block* searchBlockAndAlloc(block* this, block* prev, long n, block* possible, block* prevOfPossible)
searchBlockAndAlloc:
	enter_function

	# If the block is null, theres no freed block.
	test %rdi, %rdi
	jnz .not_null

	test %rcx, %rcx
	jz .create_block_at_end

	mov %rcx, %rdi
	mov %r8, %rsi
	call alloc

	leave_function

.create_block_at_end:
	mov %rdx, %rdi
	call createBlockAtEnd

	leave_function
.not_null:

	# If the block suits, use it.
	mov 8(%rdi), %rax
	cmp %rdx, %rax
	jl .try_next_block

	test %rcx, %rcx
	setz %r10b
	jz .after_test

	mov 8(%rcx), %r9
	cmp %r9, %rax
	setg %r10b
.after_test:

	test %r10b, %r10b

	cmovnz %rsi, %r8
	cmovnz %rdi, %rcx

	mov %rdi, %rsi
	mov (%rdi), %rdi
	call searchBlockAndAlloc

	leave_function
.try_next_block:
	# If the block is the last, creates a new one in the end.
	mov (%rdi), %rax
	test %rax, %rax
	jnz .use_next_block

	test %rcx, %rcx
	jz .create_block_at_end_again

	mov %r8, %rsi
	mov %rcx, %rdi
	call alloc

	leave_function

.create_block_at_end_again:
	mov %rdx, %rdi
	call createBlockAtEnd

	leave_function
.use_next_block:
	mov %rdi, %rsi
	mov %rax, %rdi
	call searchBlockAndAlloc

	leave_function

# block* alloc(block* this, block* prev, long n)
alloc:
	enter_function

	# Save %rbx because well save this on it.
	sub $16, %rsp
	mov %rbx, -8(%rbp)
	mov %rdi, %rbx

	# Check if needs to create a new block or the entirety will be alloced.
	mov %rdx, %rcx
	add $3, %rcx
	mov 8(%rdi), %r8
	cmp %rcx, %r8
	jle .dont_create_new_block

	# Get the pointer to the new block.
	mov %rdx, %r9
	shl $3, %r9
	add %rdi, %r9
	add $16, %r9

	# Add the pointer in the new block.
	mov (%rdi), %r10
	mov %r10, (%r9)

	# Add the size in the new block.
	mov %rdx, %rcx
	sub %rcx, %r8
	sub $2, %r8
	mov %r8, 8(%r9)

	# Update the size in the alloced block.
	mov %rdx, 8(%rdi)

	# Update the pointer in the previous block.
	mov %r9, (%rsi)

	jmp .after_new_block

.dont_create_new_block:
	mov (%rdi), %rax
	mov %rax, (%rsi)

.after_new_block:
	lea used, %rsi
	call searchPrev

	# Update pointers
	mov (%rax), %rcx
	mov %rcx, (%rbx)
	mov %rbx, (%rax)
	mov %rbx, %rax

	# Restore %rbx.
	mov -8(%rbp), %rbx

	leave_function

# block* searchPrev(block* this, block* tree)
searchPrev:
	enter_function

	# If tree->next null, return tree.
	mov (%rsi), %rcx
	test %rcx, %rcx
	jz .return_tree

	# If tree->next > this, return tree.
	cmp %rdi, %rcx
	jge .return_tree

	# Recurse.
	mov %rcx, %rsi
	call searchPrev

	leave_function

.return_tree:
	mov %rsi, %rax

	leave_function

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
	add brk, %rdi
	syscall

	# Properly set the block.
	mov %rax, brk
	mov (%r12), %rax
	movq $0, (%rax)
	mov %rbx, 8(%rax)

	# Restore %rbx and %r12.
	pop %r12
	pop %rbx

	leave_function

# block* getLastBlock(block* tree)
getLastBlock:
	enter_function

	mov (%rdi), %rcx
	test %rcx, %rcx
	jnz .next
	mov %rdi, %rax
	leave_function
.next:
	mov %rcx, %rdi
	call getLastBlock
	leave_function

# int liberaMem(void* bloco);
liberaMem:
	enter_function

	# Save %rbx as well save the block in it.
	sub $16, %rsp
	mov %rbx, -8(%rbp)

	# Get the true pointer, saving in %rbx.
	sub $16, %rdi
	mov %rdi, %rbx

	lea used, %rsi
	call searchPrev

	# Update pointer on used list.
	mov (%rbx), %rcx
	mov %rcx, (%rax)

	mov %rbx, %rdi
	lea freed, %rsi
	call searchPrev

	# Update pointers on freed list.
	mov (%rax), %rcx
	mov %rcx, (%rbx)
	mov %rbx, (%rax)

	# From this point on I just gave up everything.

	# Hack to avoid merging the first "block".
	cmp $freed, %rax
	je .after_merge_prev_this

	# Check if need to merge prev with this.
	mov 8(%rax), %rcx
	shl $3, %rcx
	add $16, %rcx
	add %rax, %rcx
	cmp %rcx, %rbx
	jne .after_merge_prev_this

	# Merge em.
	mov 8(%rbx), %rcx
	add 8(%rax), %rcx
	add $2, %rcx
	mov %rcx, 8(%rax)
	mov (%rbx), %rcx
	mov %rcx, (%rax)

	# Makes so "this" is actually "prev" as "this" does not exist anymore.
	mov %rax, %rbx

.after_merge_prev_this:

	# Check if need to merge this with the next.
	mov 8(%rbx), %rcx
	shl $3, %rcx
	add $16, %rcx
	add %rbx, %rcx
	cmp (%rbx), %rcx
	jne .after_merge_next

	# Merge em.
	mov 8(%rcx), %r8
	add 8(%rbx), %r8
	add $2, %r8
	mov %r8, 8(%rbx)
	mov (%rcx), %rcx
	mov %rcx, (%rbx)

.after_merge_next:

	# Restore %rbx.
	mov -8(%rbp), %rbx

	leave_function

# void imprimeMapa(void);
imprimeMapa:
	enter_function

	mov used, %rdi
	mov freed, %rsi
	call imprimeMapaRec

	mov $0x0a, %rdi
	call putchar

	leave_function

# void imprimeMapaRec(block* used, block* freed);
imprimeMapaRec:
	enter_function

	# Both are only equal when null.
	cmp %rdi, %rsi
	je .end

	# Well use %rbx to save the counter, %r12 to save the condition, %r13
	# and %r14 the args.
	push %rbx
	push %r12
	push %r13
	push %r14

	mov %rdi, %r13
	mov %rsi, %r14

	mov $'#', %rdi
	call putchar
	mov $'#', %rdi
	call putchar

	test %r13, %r13
	setz %al

	cmp %r13, %r14
	setl %r12b
	or %al, %r12b
	test %r14, %r14
	setnz %al
	and %al, %r12b
	test %r12b, %r12b
	jnz .r14
	mov 8(%r13), %rcx
	jmp .loop
.r14:
	mov 8(%r14), %rcx
.loop:
	mov %rcx, %rbx
	mov $'+', %rdi
	mov $'-', %rax
	test %r12b, %r12b
	cmovnz %rax, %rdi
	call putchar
	mov %rbx, %rcx
	loop .loop

	# Recurse.
	mov %r13, %rdi
	mov %r14, %rsi
	test %r12b, %r12b
	jnz .r14_rec
	mov (%r13), %rdi
	jmp .call_rec
.r14_rec:
	mov (%r14), %rsi
.call_rec:
	call imprimeMapaRec

	pop %r14
	pop %r13
	pop %r12
	pop %rbx

.end:
	leave_function
