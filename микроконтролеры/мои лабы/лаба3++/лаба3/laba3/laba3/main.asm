$MOD51
ORG 0000H
    LJMP START           

ORG 0023H                  
    LJMP SERIAL_ISR

ORG 0030H

START:
  
    MOV R0, #50H           
    MOV R7, #08H           
    MOV A, #41H           
INIT_RAM:
    MOV @R0, A             
    INC R0                 
    INC A                  
    DJNZ R7, INIT_RAM      

    CLR C                 
    MOV PCON, #00H        
    MOV SCON, #0C0H        
    MOV TMOD, #20H         
    MOV TH1, #0F4H         
    MOV TL1, #0F4H          

    MOV IE, #90H          
    SETB IP.4              
    SETB TR1              

    MOV R0, #50H          
    MOV R7, #08H         

    MOV A, @R0            
    MOV C, PSW.0           
    MOV TB8, C             
    INC R0               
    DEC R7                 
    MOV SBUF, A           

MAIN_LOOP:
    SJMP MAIN_LOOP         

SERIAL_ISR:
    JNB TI, CHECK_RI       
    CLR TI                
    MOV A, R7              
    JZ TX_DONE           

    MOV A, @R0            
    MOV C, PSW.0          
    MOV TB8, C            
    INC R0                 
    DEC R7                 
    MOV SBUF, A            
    RETI                  

TX_DONE:
    CLR ES                
    RETI                  

CHECK_RI:
    CLR RI                 
    RETI

END
