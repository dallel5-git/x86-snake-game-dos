org 100h
jmp start


; DONNÉES

snake_x db 40, 39, 38, 37, 251 dup(0)
snake_y db 15, 15, 15, 15, 251 dup(0)
length  db 4
dir     db 1       ; 1=Droite, 2=Gauche, 3=Haut, 4=Bas

food_x  db 100
food_y  db 50
score   db 0

; Variables pour l'interface utilisateur et l'accueil
start_time dw 0
msg_start  db 'HELLO TO THE GAME OF OUSSAMA DALLEL', 13, 10, 13, 10, 'CLICK ESPACE TO START $'
msg_score  db 'Score: $'
msg_time   db '   Temps(s): $'
msg_over   db 'GAME OVER!$'


; ÉCRAN D'ACCUEIL

start:
    ; Basculer en mode texte classique (efface l'écran)
    mov ax, 0003h
    int 10h

    ; Afficher le message d'accueil
    mov dx, msg_start
    mov ah, 09h
    int 21h

wait_space:
    ; Attendre une frappe clavier
    mov ah, 00h
    int 16h

    ; Vérifier si c'est la touche ESPACE (ASCII 20h)
    cmp al, ' '
    jne wait_space  ; Si ce n'est pas Espace, on continue d'attendre


; INITIALISATION DU JEU

init_game:
    mov ax, 0013h   ; Mode graphique 320x200, 256 couleurs
    int 10h

    ; Initialisation de l'horloge de départ
    mov ah, 00h
    int 1Ah         ; Lit les 'ticks' d'horloge dans DX
    mov [start_time], dx


; BOUCLE PRINCIPALE

main_loop:
    call input
    call update
    call check_collision
    call check_food
    call draw
    call draw_ui    
    call delay
    jmp main_loop


; SAISIE CLAVIER

input:
    mov ah, 01h
    int 16h
    jz no_key

    mov ah, 00h
    int 16h

    cmp al, 1Bh     ; Echap
    je exit_game

    cmp ah, 4Dh     ; Droite
    je set_right
    cmp ah, 4Bh     ; Gauche
    je set_left
    cmp ah, 48h     ; Haut
    je set_up
    cmp ah, 50h     ; Bas
    je set_down
    ret

exit_game:
    mov ax, 0003h
    int 10h
    mov ax, 4C00h
    int 21h

set_right:
    cmp byte [dir], 2
    je no_key
    mov byte [dir], 1
    ret
set_left:
    cmp byte [dir], 1
    je no_key
    mov byte [dir], 2
    ret
set_up:
    cmp byte [dir], 4
    je no_key
    mov byte [dir], 3
    ret
set_down:
    cmp byte [dir], 3
    je no_key
    mov byte [dir], 4
    ret
no_key:
    ret


; MISE À JOUR POSITION

update:
    mov cl, byte [length]
    xor ch, ch
    dec cx
    jz update_head
    mov si, cx

shift_loop:
    mov di, si
    dec di
    mov al, [snake_x + di]
    mov [snake_x + si], al
    mov al, [snake_y + di]
    mov [snake_y + si], al
    dec si
    jnz shift_loop

update_head:
    mov al, [dir]
    cmp al, 1
    je move_r
    cmp al, 2
    je move_l
    cmp al, 3
    je move_u
    cmp al, 4
    je move_d
    ret

move_r:
    inc byte [snake_x]
    ret
move_l:
    dec byte [snake_x]
    ret
move_u:
    dec byte [snake_y]
    ret
move_d:
    inc byte [snake_y]
    ret

 
; DÉTECTION DE COLLISION 
 
check_collision:
    ; 1. Collision Bordures Écran
    mov al, [snake_y]
    cmp al, 10      ; Protection UI (y < 10)
    jc game_over
    cmp al, 190     ; Mur du bas
    jnc game_over

    mov al, [snake_x]
    cmp al, 0       ; Mur gauche
    je game_over
    cmp al, 250     ; Mur droit
    jnc game_over

    ; 2. Collision Murs Internes
    ; Mur 1 : y = 60, x de 60 à 260
    mov al, [snake_y]
    cmp al, 60
    jne check_wall2
    mov al, [snake_x]
    cmp al, 60
    jc check_wall2
    cmp al, 250
    jnc check_wall2
    jmp game_over

check_wall2:
    ; Mur 2 : y = 140, x de 60 à 260
    mov al, [snake_y]
    cmp al, 140
    jne check_self
    mov al, [snake_x]
    cmp al, 60
    jc check_self
    cmp al, 250
    jnc check_self
    jmp game_over

    ; 3. Collision avec son propre corps
check_self:
    mov cl, [length]
    xor ch, ch
    dec cx
    mov si, 1

coll_loop:
    mov al, [snake_x]
    cmp al, [snake_x + si]
    jne next_coll
    mov al, [snake_y]
    cmp al, [snake_y + si]
    je game_over

next_coll:
    inc si
    loop coll_loop
    ret

game_over:
    mov ax, 0003h
    int 10h

    mov dx, msg_over
    mov ah, 09h
    int 21h

    mov ax, 4C00h
    int 21h

 
; SYSTÈME DE NOURRITURE
 
check_food:
    mov al, [snake_x]
    cmp al, [food_x]
    jne end_food
    mov al, [snake_y]
    cmp al, [food_y]
    jne end_food

    ; Manger la nourriture
    inc byte [length]
    inc byte [score]

    ; Génération d'une nouvelle pomme
    mov al, [food_x]
    add al, 43
    cmp al, 240
    jc skip_x
    sub al, 200
skip_x:
    mov [food_x], al

    mov al, [food_y]
    add al, 27
    cmp al, 180
    jc skip_y
    sub al, 150
skip_y:
    ; S'assurer qu'elle n'est pas dans l'UI
    cmp al, 10
    jnc check_food_walls
    add al, 20

check_food_walls:
    ; S'assurer que la nourriture n'apparait pas sur les murs
    cmp al, 60
    je fix_food
    cmp al, 140
    je fix_food
    jmp save_food_y

fix_food:
    mov bl, [food_x]
    cmp bl, 60
    jc save_food_y
    cmp bl, 250
    jnc save_food_y
    ; Décale la nourriture vers le bas si elle est sur un mur
    add al, 10 

save_food_y:
    mov [food_y], al

end_food:
    ret

 
; AFFICHAGE GRAPHIQUE
 
draw:
    mov ax, 0A000h
    mov es, ax
    cld             ; S'assure que la copie de mémoire se fait vers l'avant
    xor di, di
    mov cx, 64000
    xor al, al
    rep stosb       ; Efface l'écran (fond noir)

    ; 1. Dessiner les Murs Internes (Bleu Clair = 9)
    ; Mur 1 (y=60)
    mov ax, 60
    mov bx, 320
    mul bx
    add ax, 60      ; x de départ = 60
    mov di, ax
    mov cx, 190     ; Longueur du mur
    mov al, 9       ; Couleur bleu clair
    rep stosb

    ; Mur 2 (y=140)
    mov ax, 140
    mov bx, 320
    mul bx
    add ax, 60      ; x de départ = 60
    mov di, ax
    mov cx, 190     ; Longueur du mur
    mov al, 9       ; Couleur bleu clair
    rep stosb

    ; 2. Dessiner la Nourriture (Rouge = 4)
    mov al, [food_y]
    xor ah, ah
    mov bx, 320
    mul bx
    mov bx, ax
    mov al, [food_x]
    xor ah, ah
    add bx, ax
    mov di, bx
    mov byte [es:di], 4

    ; 3. Dessiner le Serpent (Vert = 10)
    mov cl, byte [length]
    xor ch, ch
    xor si, si

draw_loop:
    mov al, [snake_y + si]
    xor ah, ah
    mov bx, 320
    mul bx
    mov bx, ax
    
    mov al, [snake_x + si]
    xor ah, ah
    add bx, ax
    mov di, bx
    
    mov byte [es:di], 10
    inc si
    loop draw_loop
    ret

 
; INTERFACE UTILISATEUR (UI) - Score & Temps
 
draw_ui:
    mov ah, 02h
    mov bh, 00h
    mov dh, 00h
    mov dl, 00h
    int 10h

    mov dx, msg_score
    mov ah, 09h
    int 21h

    mov al, [score]
    xor ah, ah
    call print_num

    mov dx, msg_time
    mov ah, 09h
    int 21h

    mov ah, 00h
    int 1Ah
    mov ax, dx
    sub ax, [start_time]
    xor dx, dx
    mov cx, 18
    div cx
    call print_num
    ret

 
; SOUS-ROUTINE : AFFICHER UN NOMBRE ENTIER (AX)
 
print_num:
    push ax
    push bx
    push cx
    push dx

    mov cx, 0
    mov bx, 10
divide_loop:
    xor dx, dx
    div bx
    push dx
    inc cx
    test ax, ax
    jnz divide_loop

print_loop:
    pop dx
    add dl, '0'
    mov al, dl
    mov ah, 0Eh
    mov bl, 15
    int 10h
    loop print_loop

    pop dx
    pop cx
    pop bx
    pop ax
    ret

 
; TEMPORISATION
 
delay:
    push cx
    mov cx, 0FFFFh
d1:
    loop d1
    pop cx
    ret
