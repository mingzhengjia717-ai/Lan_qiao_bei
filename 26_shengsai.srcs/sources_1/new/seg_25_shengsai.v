module seg_25_shengsai(
    input wire clk,
    input wire rst,
    input wire [31:0] data_in,
    input wire [7:0] dp_in,

    output reg [7:0]seg,
    output reg [7:0]sel
    );

//定义数码管显示某个数字时的段选信号
    localparam  [7:0]   DIGIT0 = 8'hC0  ;
    localparam  [7:0]   DIGIT1 = 8'hF9  ;
    localparam  [7:0]   DIGIT2 = 8'hA4  ;
    localparam  [7:0]   DIGIT3 = 8'hB0  ;
    localparam  [7:0]   DIGIT4 = 8'h99  ;
    localparam  [7:0]   DIGIT5 = 8'h92  ;
    localparam  [7:0]   DIGIT6 = 8'h82  ;
    localparam  [7:0]   DIGIT7 = 8'hF8  ;
    localparam  [7:0]   DIGIT8 = 8'h80  ;
    localparam  [7:0]   DIGIT9 = 8'h90  ;
    localparam  [7:0]   A =      8'h88  ;
    localparam  [7:0]   F =      8'h8E  ;
    localparam  [7:0]   apart =  8'hBF  ;
    localparam  [7:0]   DIGIT10= 8'hff  ;//数码管显示不了10，当为10时让其各段全部熄灭（不选中任何一段）
    //localparam  [7:0]   DIGIT11= 8'h88  ;
    

    //无法选中8个数码管的全部，只能单独选择其中一个，然后才能进行片选，所以利用余晖效应，每个数码管选中的时间为1ms,这样
    //肉眼看到的就是全部选中，50Mhz时钟，1ms用到50000个时钟周期
    localparam COUNT_MAX = 50000;
    reg [19:0] counter;
    reg [3:0]   bits;

    always@(posedge clk or posedge rst)
    begin
        if(rst)
            counter <= 0;
        else if(counter == COUNT_MAX - 1)
            counter <= 0;
        else
            counter <= counter + 1;
    end

    //从起始索引开始连续取四位，bits为0时，取的是data_in[31:28] （28 29 30 31四位）
    wire [3:0] data_now;
    assign data_now = data_in[4*(8 - 1 - bits) +: 4];

    always@(posedge clk or posedge rst)
    begin
        if(rst)begin
            seg <= 8'b1111_1111;//为低电平时选中
            sel <= 8'b1111_1111;
        end
        else if(counter == COUNT_MAX - 1)begin
            if(bits == 7) //bits = 8 只持续一个时钟
                bits <= 0;
            else
                bits <= bits + 1;
            
            case(data_now)
                4'd0:begin seg <= DIGIT0; end
                4'd1:begin seg <= DIGIT1; end
                4'd2:begin seg <= DIGIT2; end
                4'd3:begin seg <= DIGIT3; end
                4'd4:begin seg <= DIGIT4; end
                4'd5:begin seg <= DIGIT5; end
                4'd6:begin seg <= DIGIT6; end
                4'd7:begin seg <= DIGIT7; end
                4'd8:begin seg <= DIGIT8; end
                4'd9:begin seg <= DIGIT9; end
                4'd10:begin seg <= A; end
                4'd11:begin seg <= F; end  
                4'd12:begin seg <= apart; end 
                4'd15:begin seg <= DIGIT10; end             
                default:seg <= DIGIT10;
            endcase
            sel <= ~(0000_0001 << bits);
            seg[7] <= dp_in[8 - 1 - bits]; //dp_in 1111_0111 只有第五个小数点一直亮
        end
    end    
    
    
    
endmodule
