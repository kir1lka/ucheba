$MOD51                    
ORG 0000H                 
    LJMP START            

ORG 0030H                 
START:
    CLR P1.0              
    CLR P1.1              
    MOV P0,#0FFH          
    MOV P2,#0FFH          
    SETB P3.7             
    MOV DPTR,#0C00H        
    MOV R5,#00H            
    MOV R6,#00H            
    MOV R7,#096H           
ROM_LOOP:
    MOVX A,@DPTR           
    ADD A,R5               
    MOV R5,A               
    INC DPTR              
    DJNZ R7,ROM_LOOP       
    MOV DPTR,#REFERENCE   
    CLR A                  
    MOVC A,@A+DPTR         
    XRL A,R5              
    JNZ ROM_ERROR          
    SETB P1.1             
    SJMP ROM_HALT          
ROM_ERROR:
    SETB P1.0               
ROM_HALT:
    SJMP ROM_HALT          

ORG 0300H                  
REFERENCE:
    DB 0FH                 
END                        
