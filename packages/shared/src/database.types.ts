
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[]

export type Database = {
  
  "graphql_public": {
          Tables: {
            [_ in never]: never
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "graphql":
{ Args: { "extensions"?: Json,"operationName"?: string,"query"?: string,"variables"?: Json }; Returns: Json
                           }
          }
          Enums: {
            [_ in never]: never
          }
          CompositeTypes: {
            [_ in never]: never
          }
        },"public": {
          Tables: {
            "attendance": {
                  Row: {
                    "created_at": string,"id": string,"operator_id": string,"status": Database["public"]['Enums']["attendance_status"],"student_id": string,"trip_id": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"id"?: string,"operator_id": string,"status"?: Database["public"]['Enums']["attendance_status"],"student_id": string,"trip_id": string,"updated_at"?: string
                  }
                  Update: {
                    "created_at"?: string,"id"?: string,"operator_id"?: string,"status"?: Database["public"]['Enums']["attendance_status"],"student_id"?: string,"trip_id"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "attendance_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "attendance_student_id_operator_id_fkey"
      columns: ["student_id","operator_id"]
isOneToOne: false
      referencedRelation: "students"
      referencedColumns: ["id","operator_id"]
    },{
      foreignKeyName: "attendance_trip_id_operator_id_fkey"
      columns: ["trip_id","operator_id"]
isOneToOne: false
      referencedRelation: "trips"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"calendar_days": {
                  Row: {
                    "active": boolean,"created_at": string,"day": string,"id": string,"operator_id": string,"reason": string | null,"school_id": string | null,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"created_at"?: string,"day": string,"id"?: string,"operator_id": string,"reason"?: string | null,"school_id"?: string | null,"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"created_at"?: string,"day"?: string,"id"?: string,"operator_id"?: string,"reason"?: string | null,"school_id"?: string | null,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "calendar_days_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "calendar_days_school_id_operator_id_fkey"
      columns: ["school_id","operator_id"]
isOneToOne: false
      referencedRelation: "schools"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"guardians": {
                  Row: {
                    "active": boolean,"created_at": string,"id": string,"operator_id": string,"profile_id": string,"receives_notifications": boolean,"relationship": Database["public"]['Enums']["guardian_relationship"],"student_id": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"created_at"?: string,"id"?: string,"operator_id": string,"profile_id": string,"receives_notifications"?: boolean,"relationship": Database["public"]['Enums']["guardian_relationship"],"student_id": string,"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"created_at"?: string,"id"?: string,"operator_id"?: string,"profile_id"?: string,"receives_notifications"?: boolean,"relationship"?: Database["public"]['Enums']["guardian_relationship"],"student_id"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "guardians_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "guardians_profile_id_fkey"
      columns: ["profile_id"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "guardians_student_id_operator_id_fkey"
      columns: ["student_id","operator_id"]
isOneToOne: false
      referencedRelation: "students"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"invitations": {
                  Row: {
                    "accepted_at": string | null,"active": boolean,"created_at": string,"expires_at": string,"id": string,"invited_by": string,"operator_id": string,"phone": string,"relationship": Database["public"]['Enums']["guardian_relationship"] | null,"role": Database["public"]['Enums']["membership_role"] | null,"student_id": string | null,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "accepted_at"?: string | null,"active"?: boolean,"created_at"?: string,"expires_at"?: string,"id"?: string,"invited_by"?: string,"operator_id": string,"phone": string,"relationship"?: Database["public"]['Enums']["guardian_relationship"] | null,"role"?: Database["public"]['Enums']["membership_role"] | null,"student_id"?: string | null,"updated_at"?: string
                  }
                  Update: {
                    "accepted_at"?: string | null,"active"?: boolean,"created_at"?: string,"expires_at"?: string,"id"?: string,"invited_by"?: string,"operator_id"?: string,"phone"?: string,"relationship"?: Database["public"]['Enums']["guardian_relationship"] | null,"role"?: Database["public"]['Enums']["membership_role"] | null,"student_id"?: string | null,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "invitations_invited_by_fkey"
      columns: ["invited_by"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "invitations_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "invitations_student_id_operator_id_fkey"
      columns: ["student_id","operator_id"]
isOneToOne: false
      referencedRelation: "students"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"location_pings": {
                  Row: {
                    "created_at": string,"id": number,"location": unknown,"operator_id": string,"trip_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"id"?: never,"location": unknown,"operator_id": string,"trip_id": string
                  }
                  Update: {
                    "created_at"?: string,"id"?: never,"location"?: unknown,"operator_id"?: string,"trip_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "location_pings_trip_id_operator_id_fkey"
      columns: ["trip_id","operator_id"]
isOneToOne: false
      referencedRelation: "trips"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"location_pings_y2026m12": {
                  Row: {
                    "created_at": string,"id": number,"location": unknown,"operator_id": string,"trip_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"id"?: never,"location": unknown,"operator_id": string,"trip_id": string
                  }
                  Update: {
                    "created_at"?: string,"id"?: never,"location"?: unknown,"operator_id"?: string,"trip_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"location_pings_y2027m01": {
                  Row: {
                    "created_at": string,"id": number,"location": unknown,"operator_id": string,"trip_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"id"?: never,"location": unknown,"operator_id": string,"trip_id": string
                  }
                  Update: {
                    "created_at"?: string,"id"?: never,"location"?: unknown,"operator_id"?: string,"trip_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"memberships": {
                  Row: {
                    "active": boolean,"created_at": string,"id": string,"operator_id": string,"profile_id": string,"role": Database["public"]['Enums']["membership_role"],"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"created_at"?: string,"id"?: string,"operator_id": string,"profile_id": string,"role": Database["public"]['Enums']["membership_role"],"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"created_at"?: string,"id"?: string,"operator_id"?: string,"profile_id"?: string,"role"?: Database["public"]['Enums']["membership_role"],"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "memberships_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "memberships_profile_id_fkey"
      columns: ["profile_id"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    }
                  ]
                },"operators": {
                  Row: {
                    "active": boolean,"country": string,"created_at": string,"currency": string,"id": string,"name": string,"plan": string,"timezone": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"country": string,"created_at"?: string,"currency": string,"id"?: string,"name": string,"plan"?: string,"timezone": string,"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"country"?: string,"created_at"?: string,"currency"?: string,"id"?: string,"name"?: string,"plan"?: string,"timezone"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    
                  ]
                },"profiles": {
                  Row: {
                    "active": boolean,"created_at": string,"full_name": string | null,"id": string,"locale": string,"phone": string | null,"push_token": string | null,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"created_at"?: string,"full_name"?: string | null,"id": string,"locale"?: string,"phone"?: string | null,"push_token"?: string | null,"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"created_at"?: string,"full_name"?: string | null,"id"?: string,"locale"?: string,"phone"?: string | null,"push_token"?: string | null,"updated_at"?: string
                  }
                  Relationships: [
                    
                  ]
                },"route_stops": {
                  Row: {
                    "active": boolean,"created_at": string,"id": string,"location": unknown,"notify_radius_m": number,"operator_id": string,"route_id": string,"stop_order": number,"student_id": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"created_at"?: string,"id"?: string,"location": unknown,"notify_radius_m"?: number,"operator_id": string,"route_id": string,"stop_order": number,"student_id": string,"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"created_at"?: string,"id"?: string,"location"?: unknown,"notify_radius_m"?: number,"operator_id"?: string,"route_id"?: string,"stop_order"?: number,"student_id"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "route_stops_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "route_stops_route_id_operator_id_fkey"
      columns: ["route_id","operator_id"]
isOneToOne: false
      referencedRelation: "routes"
      referencedColumns: ["id","operator_id"]
    },{
      foreignKeyName: "route_stops_student_id_operator_id_fkey"
      columns: ["student_id","operator_id"]
isOneToOne: false
      referencedRelation: "students"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"routes": {
                  Row: {
                    "active": boolean,"code": string,"created_at": string,"id": string,"operator_id": string,"school_id": string,"shift": Database["public"]['Enums']["route_shift"],"updated_at": string,"vehicle_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"code"?: string,"created_at"?: string,"id"?: string,"operator_id": string,"school_id": string,"shift": Database["public"]['Enums']["route_shift"],"updated_at"?: string,"vehicle_id": string
                  }
                  Update: {
                    "active"?: boolean,"code"?: string,"created_at"?: string,"id"?: string,"operator_id"?: string,"school_id"?: string,"shift"?: Database["public"]['Enums']["route_shift"],"updated_at"?: string,"vehicle_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "routes_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "routes_school_id_operator_id_fkey"
      columns: ["school_id","operator_id"]
isOneToOne: false
      referencedRelation: "schools"
      referencedColumns: ["id","operator_id"]
    },{
      foreignKeyName: "routes_vehicle_id_operator_id_fkey"
      columns: ["vehicle_id","operator_id"]
isOneToOne: false
      referencedRelation: "vehicles"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"schools": {
                  Row: {
                    "active": boolean,"created_at": string,"geofence_radius_m": number,"id": string,"location": unknown,"name": string,"operator_id": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"created_at"?: string,"geofence_radius_m"?: number,"id"?: string,"location": unknown,"name": string,"operator_id": string,"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"created_at"?: string,"geofence_radius_m"?: number,"id"?: string,"location"?: unknown,"name"?: string,"operator_id"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "schools_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    }
                  ]
                },"students": {
                  Row: {
                    "active": boolean,"created_at": string,"full_name": string,"id": string,"operator_id": string,"school_id": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"created_at"?: string,"full_name": string,"id"?: string,"operator_id": string,"school_id": string,"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"created_at"?: string,"full_name"?: string,"id"?: string,"operator_id"?: string,"school_id"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "students_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "students_school_id_operator_id_fkey"
      columns: ["school_id","operator_id"]
isOneToOne: false
      referencedRelation: "schools"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"trip_events": {
                  Row: {
                    "created_at": string,"created_by": string | null,"id": string,"operator_id": string,"student_id": string | null,"trip_id": string,"type": Database["public"]['Enums']["trip_event_type"]
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"created_by"?: string | null,"id"?: string,"operator_id": string,"student_id"?: string | null,"trip_id": string,"type": Database["public"]['Enums']["trip_event_type"]
                  }
                  Update: {
                    "created_at"?: string,"created_by"?: string | null,"id"?: string,"operator_id"?: string,"student_id"?: string | null,"trip_id"?: string,"type"?: Database["public"]['Enums']["trip_event_type"]
                  }
                  Relationships: [
                    {
      foreignKeyName: "trip_events_created_by_fkey"
      columns: ["created_by"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "trip_events_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "trip_events_student_id_operator_id_fkey"
      columns: ["student_id","operator_id"]
isOneToOne: false
      referencedRelation: "students"
      referencedColumns: ["id","operator_id"]
    },{
      foreignKeyName: "trip_events_trip_id_operator_id_fkey"
      columns: ["trip_id","operator_id"]
isOneToOne: false
      referencedRelation: "trips"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"trips": {
                  Row: {
                    "created_at": string,"driver_id": string,"ended_at": string | null,"id": string,"operator_id": string,"route_id": string,"service_date": string,"started_at": string | null,"status": Database["public"]['Enums']["trip_status"],"updated_at": string,"vehicle_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"driver_id": string,"ended_at"?: string | null,"id"?: string,"operator_id": string,"route_id": string,"service_date": string,"started_at"?: string | null,"status"?: Database["public"]['Enums']["trip_status"],"updated_at"?: string,"vehicle_id": string
                  }
                  Update: {
                    "created_at"?: string,"driver_id"?: string,"ended_at"?: string | null,"id"?: string,"operator_id"?: string,"route_id"?: string,"service_date"?: string,"started_at"?: string | null,"status"?: Database["public"]['Enums']["trip_status"],"updated_at"?: string,"vehicle_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "trips_driver_id_fkey"
      columns: ["driver_id"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "trips_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "trips_route_id_operator_id_fkey"
      columns: ["route_id","operator_id"]
isOneToOne: false
      referencedRelation: "routes"
      referencedColumns: ["id","operator_id"]
    },{
      foreignKeyName: "trips_vehicle_id_operator_id_fkey"
      columns: ["vehicle_id","operator_id"]
isOneToOne: false
      referencedRelation: "vehicles"
      referencedColumns: ["id","operator_id"]
    }
                  ]
                },"vehicles": {
                  Row: {
                    "active": boolean,"capacity": number,"created_at": string,"default_driver_id": string | null,"id": string,"operator_id": string,"plate": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "active"?: boolean,"capacity": number,"created_at"?: string,"default_driver_id"?: string | null,"id"?: string,"operator_id": string,"plate": string,"updated_at"?: string
                  }
                  Update: {
                    "active"?: boolean,"capacity"?: number,"created_at"?: string,"default_driver_id"?: string | null,"id"?: string,"operator_id"?: string,"plate"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "vehicles_default_driver_id_fkey"
      columns: ["default_driver_id"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "vehicles_operator_id_fkey"
      columns: ["operator_id"]
isOneToOne: false
      referencedRelation: "operators"
      referencedColumns: ["id"]
    }
                  ]
                }
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "_meta_wa_otp_body":
{ Args: { "otp": string,"phone": string,"template": string }; Returns: Json
                           },
"add_self_as_driver":
{ Args: { "operator_id": string }; Returns: string
                           },
"create_operator":
{ Args: { "country": string,"currency": string,"name": string,"timezone": string }; Returns: string
                           },
"invite_driver":
{ Args: { "operator_id": string,"phone": string }; Returns: string
                           },
"my_links":
{ Args: Record<PropertyKey, never>; Returns: {
              "kind": string,"operator_id": string,"operator_name": string,"role": Database["public"]['Enums']["membership_role"],"student_id": string,"student_name": string
            }[]
                           },
"send_sms_hook":
{ Args: { "event": Json }; Returns: Json
                           },
"set_push_token":
{ Args: { "token"?: string }; Returns: undefined
                           }
          }
          Enums: {
            "attendance_status": "expected"|"absent_notified"|"boarded"|"no_show"|"delivered","guardian_relationship": "mother"|"father"|"grandparent"|"legal_guardian"|"other","membership_role": "owner"|"driver"|"staff","route_shift": "am"|"pm","trip_event_type": "started"|"near_stop"|"arrived_at_school"|"ended"|"driver_changed"|"vehicle_changed"|"issue","trip_status": "scheduled"|"in_progress"|"completed"|"cancelled"
          }
          CompositeTypes: {
            [_ in never]: never
          }
        }
}

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
  ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
      Row: infer R
    }
    ? R
    : never
  : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Insert: infer I
    }
    ? I
    : never
  : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Update: infer U
    }
    ? U
    : never
  : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
  ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
  ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never

export const Constants = {
  "graphql_public": {
          Enums: {
            
          }
        },"public": {
          Enums: {
            "attendance_status": ["expected", "absent_notified", "boarded", "no_show", "delivered"],"guardian_relationship": ["mother", "father", "grandparent", "legal_guardian", "other"],"membership_role": ["owner", "driver", "staff"],"route_shift": ["am", "pm"],"trip_event_type": ["started", "near_stop", "arrived_at_school", "ended", "driver_changed", "vehicle_changed", "issue"],"trip_status": ["scheduled", "in_progress", "completed", "cancelled"]
          }
        }
} as const
