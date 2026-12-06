$MOD51

ORG 0000H
    LJMP START

ORG 0030H
START:
    CLR P1.0         
    CLR P1.1            
    MOV P0,#0FFH       
    MOV P2,#0FFH       
    SETB P3.6          
    SETB P3.7         
    MOV DPTR,#1000H     
    MOV R6,#04H
    MOV R7,#00H
RAM_LOOP:
    MOV A,#0FFH        
    MOVX @DPTR,A       
    MOVX A,@DPTR      
    XRL A,#0FFH       
    JNZ RAM_ERROR      
    INC DPTR           
    DJNZ R7,RAM_LOOP   
    DJNZ R6,RAM_LOOP   
    SETB P1.1          
    SJMP RAM_HALT      
RAM_ERROR:
    SETB P1.0          
RAM_HALT:
    SJMP RAM_HALT        
END
