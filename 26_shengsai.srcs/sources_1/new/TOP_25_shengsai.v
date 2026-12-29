///////////////////////////////////25��ʡ����///////////////////////////////////
module TOP_25_shengsai(
    input sys_clk,
    input sys_rst,
    input [3:0]key,
    
    output wire led1,
    output wire led2,
    output wire [5:0]led,
    output wire[7:0]seg,
    output wire[7:0]sel,
    output wire square,
    output wire scl,
    inout sda

    );
    
    wire [3:0]key_flag;
    wire [31:0]data_seg;
    
   wire [15:0]adc_i2c_data; 
   wire [7:0]adc_value;
   assign adc_value = adc_i2c_data[11:4];//������adc��ֵ
 
  
    
    
    square_set square_set_inst(
        .clk        (sys_clk)    ,   
        .rst        (sys_rst)    ,
        .s1_flag    (key_flag[0]),
        .s2_flag    (key_flag[1]),
        .s3_flag    (key_flag[2]),
        .s4_flag    (key_flag[3]),
        .adc_value  (adc_value)  ,
                    
        .square_out (square)    ,
        .seg_data   (data_seg) ,
        .led1       (led1),
        .led2       (led2),
        .led3       (led[0])
    );
    
    
    
    
    
    
    
    seg_25_shengsai seg_led_inst(
        .clk     (sys_clk)   ,
        .rst     (sys_rst)   ,
        .data_in (data_seg)   ,
        .dp_in   (8'b1111_1111)   ,
                
        .seg      (seg)   ,
        .sel      (sel)
    );
    
    
    
//��ADC����
reg start;
always@(posedge sys_clk or posedge sys_rst)begin
    if(sys_rst)
        start <= 1'b0;
    else
        start <= 1'b1;
end
reg rw_falg;//һֱ����Ϊ��
always@(posedge sys_clk or posedge sys_rst)begin
    if(sys_rst)
        rw_falg <= 1'b1;
    else
        rw_falg <= 1'b1;
end    




iic_drive
#(
    .P_SYS_CLK         ( 28'd50_000_000) ,  //系统时钟频率
    .P_IIC_SCL         ( 28'd125_000   ) ,  //IIC SCL时钟频率 
    .P_DEVICE_ADDR     ( 7 'b1010_100  ) ,  //IIC从设�? 器件地址(电位器器件地�?:1010_100)
    .P_ADDR_BYTE_NUM   ( 8 'd1         ) ,  //IIC从设�? 数据地址字节�?
    .P_DATA_BYTE_NUM   ( 8 'd2         )     //IIC 1 次操�? 传输数据字节�?
)iic_drive_inst
(
    .iic_clk           (sys_clk)                 ,
    .iic_rst           (sys_rst)                 ,
                       
    .iic_start         (start)                 ,   //读写操作�?始信�?     0:     1:�?�?
    .iic_ready         ()                 ,   //设备忙�?�闲指示信号   0:繁忙  1:空闲
    .iic_rw_flag       (rw_falg)                 ,   //读写标志信号         0:�?    1：读 
                       
    .iic_word_addr     (8'h00)                 ,   //读写的数据地�?       
    .iic_wdata         ()                 ,   //写的数据 (先写高字节数据的高位)   
                       
    .iic_rdata         (adc_i2c_data)                 ,   //读的数据 (先读高字节数据的高位) 
    .iic_rdata_valid   ()                 ,   //读数据有效信�?       0:无效    1:有效
                       
    .iic_ack_error     ()                 ,   //应答失败信号         0:应答正常 1:应答失败
                       
    .iic_scl           (scl)                 ,   //IIC SCL 
    .iic_sda           (sda)                     //IIC SDA
);
    
key_fliter_myself 
#(
    .CNT_MAX(20'd999_999) 
)key_filter_inst0
(
    .sys_clk (sys_clk)     ,   
    .sys_rst (sys_rst)  ,   
    .key_in  (key[0])    ,   
             
    .key_flag(key_flag[0])        
    );    
key_fliter_myself 
#(
    .CNT_MAX(20'd999_999) 
)key_filter_inst1
(
    .sys_clk (sys_clk)     ,   
    .sys_rst (sys_rst)  ,   
    .key_in  (key[1])    ,   
             
    .key_flag(key_flag[1])        
    );    
key_fliter_myself 
#(
    .CNT_MAX(20'd999_999) 
)key_filter_inst2
(
    .sys_clk (sys_clk)     ,   
    .sys_rst (sys_rst)  ,   
    .key_in  (key[2])    ,   
             
    .key_flag(key_flag[2])        
    );    
key_fliter_myself 
#(
    .CNT_MAX(20'd999_999) 
)key_filter_inst3
(
    .sys_clk (sys_clk)     ,   
    .sys_rst (sys_rst)  ,   
    .key_in  (key[3])    ,   
             
    .key_flag(key_flag[3])        
    );       
endmodule
