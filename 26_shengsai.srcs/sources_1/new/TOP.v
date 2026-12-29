///////////////////////////////26年省赛题/////////////////////
module TOP(
    input clk,
    input rst,
    input [3:0]key,

    output [7:0]seg,
    output [7:0]sel,
    output reg square,
    output scl,
    inout sda,
    output reg [5:0]led,
    output reg led7,
    output reg led8
);

//状态机参数
reg [5:0] current_state;
reg [5:0] current_state_last; //对状态打拍
localparam IDLE       = 6'b000_001;
localparam LOAD       = 6'b000_010;
localparam PROCESS    = 6'b000_100;
localparam INSPECT    = 6'b001_000;
localparam UNLOAD     = 6'b010_000;
localparam ERROR      = 6'b100_000;

//ADC参数
wire [15:0] adc_i2c_data;
wire [7:0]adc_value;
assign adc_value = adc_i2c_data[11:4];

wire [3:0]key_flag;

//Load状态结束标志
reg load_end_flag;
reg process_end_flag;
reg inspect_end_flag;
reg unload_end_flag_then_load;
reg unload_end_flag_then_idle;


//计时器
parameter counter_1s_Max = 26'd50_000_000;
reg [25:0]counter_1s;
reg [3:0]cnt_1s;
reg counter_en;

//初始时间
reg [3:0]Time_set;
//剩余时间
reg [3:0]Time_leave;

//数码管参数
reg [31:0] seg_data;

//循环次数
reg [3:0] N;
reg [3:0] N_seg;

//暂停标志
reg pause_flag;

//信号设置
parameter square_f_counter_Max = 16'd50_000;
reg [15:0] square_f_counter;

//led6闪烁时间
parameter led6_flash_counter_MAX = 24'd10_000_000;
reg [23:0]led6_flash_counter;

//current_state_last
always@(posedge clk or posedge rst)begin
if(rst)begin
    current_state_last <= IDLE;
end
else current_state_last <= current_state;
end

//counter_en
always@(posedge clk or posedge rst)begin
if(rst)begin
    counter_en <= 1'd0;
end
else if(current_state != IDLE)
    counter_en <= 1'd1;
else counter_en <= 1'd0;
end

always@(posedge clk or posedge rst)begin
if(rst)begin
    current_state <= IDLE;
end
else begin
    case(current_state)
        IDLE:begin
            if((adc_value >= 8'd128)&&(key_flag[0] == 1'd1))
                current_state <= LOAD;
            else current_state <= IDLE;
        end
        LOAD:begin
            if(load_end_flag)
                current_state <= PROCESS;
        end
        PROCESS:begin
            if(process_end_flag)
                current_state <= INSPECT;
        end
        INSPECT:begin
             if(adc_value < 32)
                current_state <= ERROR;
            else if(inspect_end_flag)
                current_state <= UNLOAD; 
            //if(inspect_end_flag)
            //    current_state <= UNLOAD;
            //else if(adc_value > 31)
            //    current_state <= current_state;
            //else if((adc_value <= 8'd31)&&(adc_value >= 8'd0))
            //    current_state <= ERROR;
        end
        UNLOAD:begin
            if(unload_end_flag_then_load)
                current_state <= LOAD;
            else if(unload_end_flag_then_idle)
                current_state <= IDLE;
        end
        ERROR:begin
            if(key_flag[3])
                current_state <= IDLE;
            else
                current_state <= ERROR;
        end
    endcase
end
end

//暂停标志
always@(posedge clk or posedge rst)begin
if(rst)begin
    pause_flag <= 1'd0;
end
else if(current_state != IDLE)
    if(key_flag[2])
        pause_flag <= ~pause_flag;
end

// counter_1s
always@(posedge clk or posedge rst)begin
if(rst)begin
    counter_1s <= 26'd0;
end
else if(counter_en)begin
    if(pause_flag == 1'b0)begin
        if(current_state != ERROR)begin
            if (counter_1s == counter_1s_Max - 1'd1)
                counter_1s <= 26'd0;
            //不用加按下key1
            else if(load_end_flag)
                counter_1s <= 26'd0;
            else if(process_end_flag)
                counter_1s <= 26'd0;
            else if(inspect_end_flag)
                counter_1s <= 26'd0;
            else if(unload_end_flag_then_load)
                counter_1s <= 26'd0;
            else if(unload_end_flag_then_idle)
                counter_1s <= 26'd0;
            else
                counter_1s <= counter_1s+1'd1;
        end
        else counter_1s <= counter_1s;
    end
    else counter_1s <= counter_1s;
    end
end

//cnt_1s
always@(posedge clk or posedge rst)begin
if(rst)begin
    cnt_1s <= 4'd0;
end
else if(current_state != IDLE)begin
    if(load_end_flag)      cnt_1s <= 4'd0;
    else if(process_end_flag) cnt_1s <= 4'd0;
    else if(inspect_end_flag) cnt_1s <= 4'd0;
    else if(unload_end_flag_then_load) cnt_1s <= 4'd0;
    else if(unload_end_flag_then_idle) cnt_1s <= 4'd0;
    else if(counter_1s == counter_1s_Max - 1'd1) cnt_1s <= cnt_1s+1'd1;
end
else cnt_1s <= 4'd0;
end

//Time_set
always@(posedge clk or posedge rst)begin
if(rst)begin
    Time_set <= 4'd0;
end
else begin
    case(current_state)
        LOAD: Time_set <= 4'd5;
        PROCESS: Time_set <= 4'd8;
        INSPECT: Time_set <= 4'd8;
        UNLOAD: Time_set <= 4'd5;
    endcase
end
end

//Time_leave
always@(posedge clk or posedge rst)begin
if(rst)begin
    Time_leave <= 4'd0;
end
else if(current_state == IDLE)
    Time_leave<=4'd5;
else if(current_state != IDLE)begin
    Time_leave <= Time_set - cnt_1s;
end
end

//////////////////////////////////////////////////////////////循环次数////////////////////////////////////////////////
always@(posedge clk or posedge rst)begin
if(rst)begin
    N <= 4'd1;
end
else if((current_state == IDLE)&&(current_state_last == UNLOAD))begin
//else if(unload_end_flag_then_idle)begin
    N <= 4'd1;//由unload跳转到idle时要变为1
end
else if((current_state == IDLE)&&(current_state_last == ERROR))begin
    N <= 4'd1;//由ERROR跳转到idle时要变为1
end
else if((current_state == UNLOAD)&&(Time_leave == 4'd0)&&(counter_1s == 2'd1))begin
    N <= N - 1'd1;//unload结束循环-1
end
else if(current_state == IDLE)begin
    if((key_flag[1])&&(N == 4'd9)) N <= 4'd1;
    else if(key_flag[1]) N <= N+1;
end
else N <= N;
end
//////数码管显示的循环次数
always@(posedge clk or posedge rst)begin
if(rst)begin
    N_seg <= 4'd1;
end
else if((current_state == IDLE)&&(current_state_last == UNLOAD))begin
//else if(unload_end_flag_then_idle)begin
    N_seg <= 4'd1;//由unload跳转到idle时要变为1
end
else if((current_state == IDLE)&&(current_state_last == ERROR))begin
    N_seg <= 4'd1;//由ERROR跳转到idle时要变为1
end
else if(current_state == IDLE)begin
    if((key_flag[1])&&(N_seg == 4'd9)) N_seg <= 4'd1;
    else if(key_flag[1]) N_seg <= N_seg+1;
end
else N_seg <= N_seg;
end

///////////////////////////////////////////////////////////////状态结束标志定义//////////////////////////////////////////////////////
//load_end_flag
always@(posedge clk or posedge rst)begin
if(rst)begin
    load_end_flag <= 1'd0;
end
else if((current_state == LOAD)&&(Time_leave == 4'd0)&&(counter_1s == 1'd1))
    load_end_flag <= 1'd1;
else load_end_flag <= 1'd0;
end


//process_end_flag
always@(posedge clk or posedge rst)begin
if(rst)begin
    process_end_flag <= 1'd0;
end
else if((current_state == PROCESS)&&(Time_leave == 4'd0)&&(counter_1s == 1'd1))
    process_end_flag <= 1'd1;
else process_end_flag <= 1'd0;
end

//inspect_end_flag
always@(posedge clk or posedge rst)begin
if(rst)begin
    inspect_end_flag <= 1'd0;
end
else if((current_state == INSPECT)&&(Time_leave == 4'd0)&&(counter_1s == 1'd1))
    inspect_end_flag <= 1'd1;
else inspect_end_flag <= 1'd0;
end

//unload_end_flag_then_load unload结束后跳转到load
always@(posedge clk or posedge rst)begin
if(rst)begin
    unload_end_flag_then_load <= 1'd0;
end
else if((current_state == UNLOAD)&&(Time_leave == 4'd0)&&(counter_1s == 2'd2)&&(N >= 1))
    unload_end_flag_then_load <= 1'd1;
else unload_end_flag_then_load <= 1'd0;
end

//unload_end_flag_then_idle unload结束后跳转到idle
always@(posedge clk or posedge rst)begin
if(rst)begin
    unload_end_flag_then_idle <= 1'd0;
    end
else if((current_state == UNLOAD)&&(Time_leave == 4'd0)&&(counter_1s == 2'd2)&&(N == 0))
 unload_end_flag_then_idle <= 1'd1;
else unload_end_flag_then_idle <= 1'd0;
end

//adc的值传给数码管
wire [3:0]adc_value_ge;
wire [3:0]adc_value_shi;
wire [3:0]adc_value_bai;
assign adc_value_ge = adc_value%10;
assign adc_value_shi = (adc_value >= 10)?((adc_value/10)%10):4'hf;
assign adc_value_bai = (adc_value >= 100)?((adc_value/100)%10):4'hf;

////////////////////////////////////////////////////////////////////信号设置////////////////////////////////////////////////////////////
always@(posedge clk or posedge rst)begin
if(rst)begin
    square_f_counter <= 16'd0;
end
else if((current_state == PROCESS)||(current_state == INSPECT))begin
    if(square_f_counter == square_f_counter_Max)
        square_f_counter <= 16'd0;
    else square_f_counter <= square_f_counter + 1'd1;
end
end

always@(posedge clk or posedge rst)begin
if(rst)begin
    square <= 1'd0;
end
else if(current_state == PROCESS)begin
    if(square_f_counter < 16'd45000)
        square <= 1'd1;
    else square <= 1'd0;
end
else if(current_state == INSPECT)begin
        if(square_f_counter < 16'd5000)
            square <= 1'd1;
        else square <= 1'd0;
    end
    else square <= 1'd0;
end

/////////////////////////////////////////////////////////////////////数码管设置//////////////////////////////////////////////////////////
always@(posedge clk or posedge rst)begin
if(rst)begin
    seg_data <= 32'hffffffff;
end
else begin
    case(current_state)
        IDLE:    seg_data <= {4'd10, N_seg, 4'hf, adc_value_bai, adc_value_shi, adc_value_ge, 4'hf, 4'hf};
        LOAD:    seg_data <= {4'd10, N_seg, 4'hf, adc_value_bai, adc_value_shi, adc_value_ge, 4'hf, Time_leave};
        PROCESS: seg_data <= {4'd10, N_seg, 4'hf, adc_value_bai, adc_value_shi, adc_value_ge, 4'hf, Time_leave};
        INSPECT: seg_data <= {4'd10, N_seg, 4'hf, adc_value_bai, adc_value_shi, adc_value_ge, 4'hf, Time_leave};
        UNLOAD:  seg_data <= {4'd10, N_seg, 4'hf, adc_value_bai, adc_value_shi, adc_value_ge, 4'hf, Time_leave};
        ERROR:   seg_data <= {4'd10, N_seg, 4'hf, adc_value_bai, adc_value_shi, adc_value_ge, 4'hf, Time_leave};
    endcase
end
end

seg_led seg_inst(
    .clk    (clk),
    .rst    (rst),
    .data_in(seg_data),
    .dp_in  (8'b1111_1111),
    .seg    (seg),
    .sel    (sel)
);

//led设置
//led1
always@(posedge clk or posedge rst)begin
if(rst)begin
    led[0] <= 1'd1;
end
else if(current_state == IDLE)
    led[0] <= 1'd0;
else led[0] <= 1'd1;
end

//led2
always@(posedge clk or posedge rst)begin
if(rst)begin
    led[1] <= 1'd1;
end
else if(current_state == LOAD)
    led[1] <= 1'd0;
else led[1] <= 1'd1;
end

//led3
always@(posedge clk or posedge rst)begin
if(rst)begin
    led[2] <= 1'd1;
end
else if(current_state == PROCESS)
    led[2] <= 1'd0;
else led[2] <= 1'd1;
end

//led4
always@(posedge clk or posedge rst)begin
if(rst)begin
    led[3] <= 1'd1;
end
else if(current_state == INSPECT)
    led[3] <= 1'd0;
else led[3] <= 1'd1;
end

always@(posedge clk or posedge rst)begin
if(rst)begin
    led[4] <= 1'd1;
end
else if(current_state == UNLOAD)
    led[4] <= 1'd0;
else led[4] <= 1'd1;
end

//led6
//计数器
always@(posedge clk or posedge rst)begin
if(rst)begin
    led6_flash_counter <= 24'd0;
end
else if(current_state == ERROR)begin
    if(led6_flash_counter == led6_flash_counter_MAX)
        led6_flash_counter <= 24'd0;
    else
        led6_flash_counter <= led6_flash_counter+1'd1;
end
else led6_flash_counter <= 24'd0;
end

always@(posedge clk or posedge rst)begin
if(rst)begin
    led[5] <= 1'd1;
end
else if(current_state == ERROR)begin
    if(led6_flash_counter == led6_flash_counter_MAX - 1'd1)
        led[5] <= ~led[5];
end
else led[5] <= 1'd1;
end

//led7,8
always@(posedge clk or posedge rst)begin
if(rst)begin
    led7 <= 1'd1;
    led8 <= 1'd1;
end
else begin
    led7 <= 1'd1;
    led8 <= 1'd1;
end
end

iic_drive
#(
   .P_SYS_CLK        (28'd50_000_000) ,  //绯荤粺鏃堕挓棰戠巼
   .P_IIC_SCL        (28'd125_000   ) ,  //IIC SCL鏃堕挓棰戠巼 
   .P_DEVICE_ADDR    (7 'b1010_100  ) ,  //IIC浠庤澶? 鍣ㄤ欢鍦板潃(鐢典綅鍣ㄥ櫒浠跺湴鍧?:1010_100)
   .P_ADDR_BYTE_NUM  (8 'd1         ) ,  //IIC浠庤澶? 鏁版嵁鍦板潃瀛楄妭鏁?
   .P_DATA_BYTE_NUM  (8 'd2         )     //IIC 1 娆℃搷浣? 浼犺緭鏁版嵁瀛楄妭鏁?
)
(
    .iic_clk          (clk)                  ,
    .iic_rst          (rst)                  ,
//II.                 ()
    .iic_start        (1'd1)                  ,   //璇诲啓鎿嶄綔寮?濮嬩俊鍙?     0:     1:寮?濮?
    .iic_ready        ()                  ,   //璁惧蹇欍?侀棽鎸囩ず淇″彿   0:绻佸繖  1:绌洪棽
    .iic_rw_flag      (1'd1)                  ,   //璇诲啓鏍囧織淇″彿         0:鍐?    1锛氳 
//IIC鍐欐暟鎹? 
    . iic_word_addr          (8'h00)            ,   //璇诲啓鐨勬暟鎹湴鍧?       
    . iic_wdata              ()            ,   //鍐欑殑鏁版嵁 (鍏堝啓楂樺瓧鑺傛暟鎹殑楂樹綅)   
//II.                        ()
    . iic_rdata              (adc_i2c_data)            ,   //璇荤殑鏁版嵁 (鍏堣楂樺瓧鑺傛暟鎹殑楂樹綅) 
    . iic_rdata_valid        ()            ,   //璇绘暟鎹湁鏁堜俊鍙?       0:鏃犳晥    1:鏈夋晥
//II.                        ()
    . iic_ack_error          ()            ,   //搴旂瓟澶辫触淇″彿         0:搴旂瓟姝ｅ父 1:搴旂瓟澶辫触
//II.                        ()
    . iic_scl                (scl)            ,   //IIC SCL 
    . iic_sda                (sda)                //IIC SDA
);


key_fliter_myself#(
    .cnt_MAX(20'd999_999)
)key_fliter_myself_inst0
(
    .clk(clk),
    .rst(rst),
    .key(key[0]),
    
    .key_flag(key_flag[0])   
    );
key_fliter_myself#(
    .cnt_MAX(20'd999_999)
)key_fliter_myself_inst1
(
    .clk(clk),
    .rst(rst),
    .key(key[1]),
    
    .key_flag(key_flag[1])   
    );
key_fliter_myself#(
    .cnt_MAX(20'd999_999)
)key_fliter_myself_inst2
(
    .clk(clk),
    .rst(rst),
    .key(key[2]),
    
    .key_flag(key_flag[2])   
    );
key_fliter_myself#(
    .cnt_MAX(20'd999_999)
)key_fliter_myself_inst3
(
    .clk(clk),
    .rst(rst),
    .key(key[3]),
    
    .key_flag(key_flag[3])   
    );
endmodule