#V3.30.13-safe;_2019_03_09;_Stock_Synthesis_by_Richard_Methot_(NOAA)_using_ADMB_12.0									
#Stock Synthesis (SS) is a work of the U.S. Government and is not subject to copyright protection in the United States.									
#Foreign copyrights may apply. See copyright.txt for more information.									
1	# Benchmarks:  0=skip; 1=calc F_spr,F_btgt,F_msy; 2=calc F_spr,F0.1,F_msy; 3=add F_Blimit; 								
2	# MSY: 1= set to F(SPR); 2=calc F(MSY); 3=set to F(Btgt); 4=set to F(endyr) 								
0.3	# SPR target (e.g. 0.40)								
0.3	# Biomass target (e.g. 0.40)								
#_Bmark_years:   enter actual year, or -999 for styr, or value <=0 to be relative to endyr									
#_beg_bio	 end_bio	 beg_selex	 end_selex	 beg_relF	 end_relF	beg_recr_dist	 end_recr_dist	 beg_SRparm	 end_SRparm
-999	2023	2021	2023	2021	2023	-999	2023	-999	2023
1	#Bmark_relF_Basis: 1 = use year range; 2 = set relF same as forecast below								
2	# Forecast:	-1 = none, no forecast years;	0 = simple, single forecast year calculated;	1 = use FSPR;	2 = use FMSY;	3 = use FBtarget or F0.10;	4 = set to mean F scalar for the forecast relative F years below; and	5 = input annual F scalar	
100	# N forecast years 								
1	# F scalar (Only used if Forecast option = 5 (input annual F scalar), but is a required line in the forecast file.)								
#_ Forecast (Fcast) Years									
#_Option1 (pre 3.30.20)									
#_beg_selex	 end_selex	 beg_relF	 end_relF	beg_recruits	 end_recruits				
#2018	2022	2018	2022	2018	2022				
#0	#_Forecast Selectivity Option	Determines selectivity used in the forecast years.			0 = forecast selectivity means from year range; and	1 = forecast selectivity from annual time-varying parameters.			
#_Option 2 (recommended) :To use the new approach, enter -12345 and omit entry of the Forecast Selectivity Option.									
-12345									
#Factor	Method	Start Year	End Year	# Factor					
1	1	-999	2023	# natural mortality					
4	1	-999	2023	# recruitment distribution					
10	1	2021	2023	 # selectivity					
11	1	2021	2023	# relative F					
12	1	2018	2022	 # recruitment					
-9999	-1	-1	-1	# terminator line					
2	#Control rule method (1: ramp does catch=f(SSB), buffer on F; 2: ramp does F=f(SSB), buffer on F; 3: ramp does catch=f(SSB), buffer on catch; 4: ramp does F=f(SSB), buffer on catch)								
0.3	# Control rule Biomass level for constant F (as frac of Bzero, e.g. 0.40); (Must be > the no F level below) 								
0.1	# Control rule Biomass level for no F (as frac of Bzero, e.g. 0.10) 								
1	# Control rule target as fraction of Flimit (e.g. 0.75), negative value invokes list of [year, scalar] with filling from year to YrMax 								
3	#_N forecast loops (1=OFL only; 2=ABC; 3=get F from forecast ABC catch with allocations applied)								
3	#_First forecast loop with stochastic recruitment								
0	# Forecast recruitment:  0 = spawner recruit curve; 2 = value*(virgin recruitment); 3 = deprecated; and 4 = mean recruitment from Forecast Year range above, recruitment distribution not affected.								
0	# value is multiplier of SRR 								
0	#_Forecast loop control #5 (reserved for future bells&whistles) 								
2024	#FirstYear for caps and allocations (should be after years with fixed inputs) 								
0	# stddev of log(realized catch/target catch) in forecast (set value>0.0 to cause active impl_error)								
0	# Do West Coast gfish rebuilder output (0/1) 								
2024	# Rebuilder:  first year catch could have been set to zero (Ydecl)(-1 to set to 1999)								
2024	# Rebuilder:  year for current age structure (Yinit) (-1 to set to endyear+1)								
1	# fleet relative F:  1=use first-last alloc year; 2=read seas(row) x fleet(col) below								
3	# basis for fcast catch tuning and for fcast catch caps and allocation  (2=deadbio; 3=retainbio; 5=deadnum; 6=retainnum)								
# Conditional input if relative F choice = 2									
# enter list of:  season,  fleet, relF; if used, terminate with season=-9999									
# 1 1 0.75	# fleet 1 relF								
# 2 1 0.25	# fleet 2 relF								
#-9999	1	# terminator							
# enter list of: fleet number, max annual catch for fleets with a max; terminate with fleet=-9999									
-9999	1								
# enter list of area ID and max annual catch; terminate with area=-9999									
-9999	1								
# enter list of fleet number and allocation group assignment, if any; terminate with fleet=-9999									
-9999	-1								
#_if N allocation groups >0, list year, allocation fraction for each group 									
# list sequentially because read values fill to end of N forecast									
# terminate with -9999 in year field 									
# no allocation groups									
3	# basis for input Fcast catch: -1=read basis with each obs; 2=dead catch; 3=retained catch; 99=input Hrate(F)								
#enter list of Fcast catches; terminate with line having year=-9999									
#_Yr	Seas	Fleet	Catch (or F)	Basis					
-9999	1	1	0						
#									
999	# verify end of input 								