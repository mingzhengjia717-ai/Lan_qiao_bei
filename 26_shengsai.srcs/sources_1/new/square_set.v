module square_set(
    input clk,
    input rst,
    input s1_flag,
    input s2_flag,
    input s3_flag,
    input s4_flag,
    input [7:0]adc_value,
  
    output reg square_out,
    output reg [31:0]seg_data,
    output reg led1,
    output reg led2,
    output reg led3

    
    );
    
    parameter counter_1s_MAX = 26'd50_000_000;
    parameter counter_1khz_MAX = 26'd50_000;
    //把一个周期内相应的pwm对应的高电平持续的计数值确定
   wire [15:0]pwm_counter;
   assign pwm_counter = ((16'd50000)*adc_value)/255;
   //不能写成pwm_counter = 16'd50000*(adc_value/255)adc_value/255一直是0只有adc_value = 255时为1;

   wire[6:0]pwm;
   assign pwm = ((7'd100)*adc_value)/255;
   
   //定义录入信号数据的存储器  
   reg [15:0]square_pwm_counter[0:10];
   reg [2:0] square_time[0:10];

   reg [6:0]square_pwm[0:10];
   

    reg s3_output_busy;     //单次模式下输出忙
    reg s3_output_busy_nedge;
    reg s4_output_busy;   //连续模式下输出忙
    reg s4_output_busy_nedge;
    //设置界面的标志位
    reg set_flag;
    always@(posedge clk or posedge rst)begin
        if(rst)
            set_flag <= 1'd1;  //复位时默认是设置界面    
        else if(s3_output_busy || s4_output_busy)             
            set_flag <= 3'd0;
        else
            set_flag <= 1'd1;
    end

       //对设置界面  信号时间的设置
   reg [2:0]s2_set_time;
    always@(posedge clk or posedge rst)begin
        if(rst)
            s2_set_time <= 3'd1;      
        else if(set_flag)begin  //只有在设置界面设置时间才有效
            if((s2_set_time == 3'd5)&&(s2_flag))             
                s2_set_time <= 3'd1;
            else if(s2_flag)
                s2_set_time <= s2_set_time + 1'd1;
            end
        else if((s3_output_busy_nedge == 1)&&(s3_output_busy == 0)) //返回录入界面时时间变成1
                s2_set_time <= 3'd1;
        else if((s4_output_busy_nedge == 1)&&(s4_output_busy == 0)) //返回录入界面时时间变成1
                s2_set_time <= 3'd1;
    end
    
    
    //表示设置第几个信号的参数
    reg [3:0]set_square_cnt;
    always@(posedge clk or posedge rst)begin                                                     
        if(rst)
            set_square_cnt <= 4'd0;      
        else if(set_flag)begin
            if(s1_flag)
            set_square_cnt <= set_square_cnt + 1'd1;
            else
            set_square_cnt <= set_square_cnt;
        end //只有在录入界面设置信号的个数才能增加或减少
        //else set_square_cnt <= 4'd0;//不要在此处清零，在单次输出中还要用到设置了几个信号
        else if((s3_output_busy_nedge == 1)&&(s3_output_busy == 0))
            set_square_cnt <= 4'd0;
    end
 
    integer i;
     always@(posedge clk or posedge rst)begin
        if(rst)begin
          for(i = 0;i <= 10;i=i+1)
          begin
            square_pwm_counter[i] <= 0;
            square_time       [i] <= 0;
            square_pwm        [i] <= 0;
          end     
         end                                                     
        case(set_square_cnt)
        4'd0:begin                 //按下s1后,set_square_cnt变为1，这样就把按s1之前的信号参数存住了
            square_pwm_counter[0] <= pwm_counter;
            square_time[0] <= s2_set_time;
            square_pwm[0] <= pwm;
        end
        4'd1:begin
            square_pwm_counter[1] <= pwm_counter;
            square_time[1] <= s2_set_time;
            square_pwm[1] <= pwm;
        end
        4'd2:begin
            square_pwm_counter[2] <= pwm_counter;
            square_time[2] <= s2_set_time;
            square_pwm[2] <= pwm;
        end
        4'd3:begin
            square_pwm_counter[3] <= pwm_counter;
            square_time[3] <= s2_set_time;
            square_pwm[3] <= pwm;
        end
        4'd4:begin
            square_pwm_counter[4] <= pwm_counter;
            square_time[4] <= s2_set_time;
            square_pwm[4] <= pwm;
        end
        4'd5:begin
            square_pwm_counter[5] <= pwm_counter;
            square_time[5] <= s2_set_time;
            square_pwm[5] <= pwm;
        end
        4'd6:begin
            square_pwm_counter[6] <= pwm_counter;
            square_time[6] <= s2_set_time;
            square_pwm[6] <= pwm;
        end
       endcase 
    end
    
    //计时1s的计数器
    reg [25:0]counter_1s;
    reg [5:0] cnt_1s;//计数过了多少个1s,从0开始，为1时就代表过去了1s

    
    
     reg [3:0]square_cnt;  //为0的时候是第0个信号的参数
    
    always@(posedge clk or posedge rst)begin                                                     
        if(rst)begin
            counter_1s <= 26'd0; 
            cnt_1s <= 6'd0;
            end     
        else if(!set_flag)begin //在输出信号界面计时1s的计数器才会自增
            if((square_cnt == set_square_cnt)&&(!set_flag)&&(s4_output_busy))
                cnt_1s <= 6'd0;
            else if(counter_1s == (counter_1s_MAX - 1))begin
                counter_1s <= 26'd0;
                cnt_1s     <= cnt_1s + 1'd1;   
             end
            else
            counter_1s <= counter_1s + 1'd1;
        end 
        else begin
            counter_1s     <= 26'd0;
            cnt_1s         <= 6'd0;
        end      
    end  
    
    //计数过去了几个信号
    //reg [3:0]square_cnt;  //为0的时候是第0个信号的参数
    reg one_square_output_end_flag;
    always@(posedge clk or posedge rst)begin                                                     
        if(rst)
            one_square_output_end_flag <= 1'd0; 
        else if(!set_flag)begin //在输出信号界面计时1s的计数器才会自增
            if((cnt_1s == square_time[0])&&(counter_1s == 1'd1))
            //square_cnt <= square_cnt + 1'd1;//只能让square_cnt加一次，但这里是一直加了，在这1s内每个上升沿都会加!!!!!
            one_square_output_end_flag <= 1'd1;
            else if((cnt_1s == (square_time[0]+square_time[1]))&&(counter_1s == 1'd1))
            one_square_output_end_flag <= 1'd1;  
            else if((cnt_1s == (square_time[0]+square_time[1]+square_time[2]))&&(counter_1s == 1'd1))
            one_square_output_end_flag <= 1'd1;  
            else if((cnt_1s == (square_time[0]+square_time[1]+square_time[2]+square_time[3]))&&(counter_1s == 1'd1))
            one_square_output_end_flag <= 1'd1;  
            else if((cnt_1s == (square_time[0]+square_time[1]+square_time[2]+square_time[3]+square_time[4]))&&(counter_1s == 1'd1))
            one_square_output_end_flag <= 1'd1; 
            else if((cnt_1s == (square_time[0]+square_time[1]+square_time[2]+square_time[3]+square_time[4]+square_time[5]))&&(counter_1s == 1'd1))
            one_square_output_end_flag <= 1'd1;
            else   one_square_output_end_flag <= 1'd0;
        end 
        else begin
           one_square_output_end_flag <= 1'd0;
        end      
    end 
    
    
    always@(posedge clk or posedge rst)begin                                                     
        if(rst)
            square_cnt <= 4'd0; 
        else if(!set_flag)begin //在输出信号界面计时1s的计数器才会自增
           if((square_cnt == set_square_cnt)&&(!set_flag)&&(s4_output_busy))
                square_cnt <= 4'd0; 
           else if(one_square_output_end_flag)
             square_cnt <= square_cnt + 1'd1;
        end 
        else begin
           square_cnt <= 1'd0;
        end      
    end         
    
    
    
    //s3设置
        always@(posedge clk or posedge rst)begin
        if(rst)
            s3_output_busy <= 1'd0;  //复位时默认是设置界面    
        else if(s3_flag)             
            s3_output_busy <= ~s3_output_busy;
        else if((square_cnt == set_square_cnt)&&(!set_flag)&&(s3_output_busy))//只有在输出状态下
            s3_output_busy <= 1'd0;
    end    
   // s3_output_busy_nedge
       always@(posedge clk or posedge rst)begin
       if(rst)
           s3_output_busy_nedge <= 1'd0;  //复位时默认是设置界面    
        else s3_output_busy_nedge <= s3_output_busy;
   end    


    
    
    
    //s4设置
        always@(posedge clk or posedge rst)begin
        if(rst)
            s4_output_busy <= 1'd0;  //复位时默认是设置界面    
        else if(s4_flag)             
            s4_output_busy <= ~s4_output_busy;
    end    
 
       // s4_output_busy_nedge
       always@(posedge clk or posedge rst)begin
       if(rst)
           s4_output_busy_nedge <= 1'd0;  //复位时默认是设置界面    
        else s4_output_busy_nedge <= s4_output_busy;
   end    

    
    
    
    
    
    
    
    //PWM输出信号设置：
    //根据square_cnt来设置当前信号的pwm占空比
   reg [15:0]current_square_pwm_counter;
     always@(posedge clk or posedge rst)begin                                                     
        if(rst)
            current_square_pwm_counter <= 16'd0; 
        else if(!set_flag)begin 
            case(square_cnt)
            0:current_square_pwm_counter <= square_pwm_counter[0];
            1:current_square_pwm_counter <= square_pwm_counter[1];
            2:current_square_pwm_counter <= square_pwm_counter[2];
            3:current_square_pwm_counter <= square_pwm_counter[3];
            4:current_square_pwm_counter <= square_pwm_counter[4];
            5:current_square_pwm_counter <= square_pwm_counter[5];
            endcase 
        end       
    end        
    
  


    reg [15:0]counter_1khz;
    always@(posedge clk or posedge rst)begin            
        if(rst)
            counter_1khz <= 16'd0; 
        else if(!set_flag)begin
            if(counter_1khz == counter_1khz_MAX - 1'd1)
                counter_1khz <= 16'd0;
            else counter_1khz <= counter_1khz + 1'd1;            
        end
    end                 



    ////////////////////////////////////////////////////信号输出/////////////////////////////////////////////////////////////////////
     always@(posedge clk or posedge rst)begin                              
        if(rst)
            square_out <= 1'd0; 
        else if(!set_flag)begin
            if(counter_1khz < current_square_pwm_counter)
                 square_out <= 1'd1;
            else square_out <= 1'd0;
            end
        else if(set_flag)
            square_out <= 1'd0;
             
    end        


    
    ////////////////////////////////////////////////////数码管数据设置//////////////////////////////////////////////////////////
    
    
    
    ///给数码管的时间设置
    reg [5:0]Time_leave_1s_cnt;//输出信号时剩余时间的减数
        always@(posedge clk or posedge rst)begin                                                     
        if(rst)begin
            Time_leave_1s_cnt <= 6'd0;
            end     
        else if(!set_flag)begin //在输出信号界面计时1s的计数器才会自增
        //if(cnt_1s == square_time[0])  //只用一个时钟把Time_leave_1s_cnt清零即可，如果用这个条件那么Time_leave_1s_cnt为0的时间就是2s了，因为
        //下面counter_1s == (counter_1s_MAX - 1)时还满足cnt_1s == square_time[0]这个条件
            if((cnt_1s == square_time[0])&&(counter_1s == 1'd1))
            Time_leave_1s_cnt <= 6'd0;
            else if((cnt_1s == (square_time[0]+square_time[1]))&&(counter_1s == 1'd1))
            Time_leave_1s_cnt <= 6'd0;
            else if((cnt_1s == (square_time[0]+square_time[1]+square_time[2]))&&(counter_1s == 1'd1))
            Time_leave_1s_cnt <= 6'd0;
            else if((cnt_1s == (square_time[0]+square_time[1]+square_time[2]+square_time[3]))&&(counter_1s == 1'd1))
            Time_leave_1s_cnt <= 6'd0;
            else if((cnt_1s == (square_time[0]+square_time[1]+square_time[2]+square_time[3]+square_time[4]))&&(counter_1s == 1'd1))
            Time_leave_1s_cnt <= 6'd0;
            else if((cnt_1s == (square_time[0]+square_time[1]+square_time[2]+square_time[3]+square_time[4]+square_time[5]))&&(counter_1s == 1'd1))
            Time_leave_1s_cnt <= 6'd0;
            else if(counter_1s == (counter_1s_MAX - 1))
            Time_leave_1s_cnt <= Time_leave_1s_cnt+1'd1;     
        end 
     end 
    
    reg [7:0]Time_leave;
    always@(posedge clk or posedge rst)begin                                                     
        if(rst)
            Time_leave <= 8'd0;
        else if(!set_flag)begin
            case(square_cnt)
                0:Time_leave <= square_time[0];
                1:Time_leave <= square_time[1];
                2:Time_leave <= square_time[2];
                3:Time_leave <= square_time[3];
                4:Time_leave <= square_time[4];
                5:Time_leave <= square_time[5];
            endcase
        end
            
    end  
    //传给数码管的剩余时间
   // wire [7:0]Time_leave_seg;
   // assign Time_leave_seg = Time_leave - Time_leave_1s_cnt; 

    reg [7:0]seg_time_set;
    always@(posedge clk or posedge rst)begin              
        if(rst)
            seg_time_set <= 8'hff;
        else if(set_flag)begin
            seg_time_set <= s2_set_time;
        end
        else seg_time_set <= 8'd0;            
    end      
 
    reg [7:0]seg_time_output;
    always@(posedge clk or posedge rst)begin      
        if(rst)
            seg_time_output <= 8'hff;
        else if(!set_flag)begin
            seg_time_output <= Time_leave - Time_leave_1s_cnt;
        end
        else seg_time_output <= 8'd0;            
    end 
    

    //录入界面，对数码管的占空比的个十百位设置
    reg [3:0]pwm_seg_set_ge;
    reg [3:0]pwm_seg_set_shi;
    reg [3:0]pwm_seg_set_bai;
    always@(posedge clk or posedge rst)begin      
        if(rst)
            pwm_seg_set_ge <= 4'hf;
        else if(set_flag)begin
            pwm_seg_set_ge <= pwm % 10;
        end
        else pwm_seg_set_ge <= 4'd0;            
    end 

    always@(posedge clk or posedge rst)begin      
        if(rst)
            pwm_seg_set_shi <= 4'hf;
        else if(set_flag)begin
            if((pwm >= 0)&&(pwm <= 9))begin
                pwm_seg_set_shi <= 4'hf;
            end
            else pwm_seg_set_shi <= (pwm/10) % 10;//求十位数上的数
        end            
    end 

    always@(posedge clk or posedge rst)begin      
        if(rst)
            pwm_seg_set_bai <= 4'hf;
        else if(set_flag)begin
            if(pwm == 100)
                pwm_seg_set_bai <= 4'd1;
            else
                pwm_seg_set_bai <= 4'hf;
        end           
    end     
    
    //输出界面，对数码管的占空比的个十百位设置
    //先把当前信号的PWM取出来
    reg [6:0]current_pwm;
    always@(posedge clk or posedge rst)begin      
        if(rst)
            current_pwm <= 7'd0;
        else if(!set_flag)begin
            case(square_cnt)
            0:current_pwm <= square_pwm[0];
            1:current_pwm <= square_pwm[1];
            2:current_pwm <= square_pwm[2];
            3:current_pwm <= square_pwm[3];
            4:current_pwm <= square_pwm[4];
            5:current_pwm <= square_pwm[5];
            6:current_pwm <= square_pwm[6];
            endcase
        end           
    end     





    reg [3:0]pwm_seg_output_ge;
    reg [3:0]pwm_seg_output_shi;
    reg [3:0]pwm_seg_output_bai;
    always@(posedge clk or posedge rst)begin      
        if(rst)
            pwm_seg_output_ge <= 4'hf;
        else if(!set_flag)begin
            pwm_seg_output_ge <= current_pwm % 10;
        end
        else pwm_seg_output_ge <= 4'd0;            
    end 


    always@(posedge clk or posedge rst)begin      
        if(rst)
            pwm_seg_output_shi <= 4'hf;
        else if(!set_flag)begin
            if((current_pwm >= 0)&&(current_pwm <= 9))begin
                pwm_seg_output_shi <= 4'hf;
            end
            else pwm_seg_output_shi <= (current_pwm/10) % 10;//求十位数上的数
        end            
    end 


    always@(posedge clk or posedge rst)begin      
        if(rst)
            pwm_seg_output_bai <= 4'hf;
        else if(set_flag)begin
            if(current_pwm == 100)
                pwm_seg_output_bai <= 4'd1;
            else
                pwm_seg_output_bai <= 4'hf;
        end           
    end    
    
    //对输出给数码管的数据赋值 
    always@(posedge clk or posedge rst)begin      
        if(rst)
            seg_data <= 32'hffffffff;
        else if(set_flag)begin
            seg_data <= {4'd10,4'd1,pwm_seg_set_bai,pwm_seg_set_shi,pwm_seg_set_ge,4'd15,seg_time_set};
        end
        else if(!set_flag)
            if(s3_output_busy)
             seg_data <= {4'd11,4'd1,pwm_seg_output_bai,pwm_seg_output_shi,pwm_seg_output_ge,4'd15,seg_time_output};
            else if(s4_output_busy)
             seg_data <= {4'd11,4'd1,pwm_seg_output_bai,pwm_seg_output_shi,pwm_seg_output_ge,4'd15,seg_time_output};           
    end    
    
    
    
    /////////////////////////////////////////////////////////led设置////////////////////////////////////////////////////////////     
     always@(posedge clk or posedge rst)begin      
        if(rst)
            led1 <= 1'd1;
        else if(set_flag)begin
            led1 <= 1'd0;
        end
        else led1 <= 1'd1;      
    end 
          
     always@(posedge clk or posedge rst)begin      
        if(rst)
            led2 <= 1'd1;
        else if(!set_flag && s3_output_busy)begin
            led2 <= 1'd0;
        end
        else led2 <= 1'd1;      
    end
    
       always@(posedge clk or posedge rst)begin      
        if(rst)
            led3 <= 1'd1;
        else if(!set_flag && s4_output_busy)begin
            led3 <= 1'd0;
        end
        else led3 <= 1'd1;      
    end           
           


    
    
endmodule
