import React, { createContext, useContext, useState, ReactNode } from 'react';

interface Activity {
  id: string;
  title: string;
  type: string;
  date: string;
  location: string;
}

interface ActivitiesContextType {
  activities: Activity[];
  addActivity: (activity: Activity) => void;
  removeActivity: (id: string) => void;
}

const ActivitiesContext = createContext<ActivitiesContextType | undefined>(undefined);

export const ActivitiesProvider = ({ children }: { children: ReactNode }) => {
  const [activities, setActivities] = useState<Activity[]>([]);

  const addActivity = (activity: Activity) => {
    setActivities([...activities, activity]);
  };

  const removeActivity = (id: string) => {
    setActivities(activities.filter(a => a.id !== id));
  };

  return (
    <ActivitiesContext.Provider
      value={{
        activities,
        addActivity,
        removeActivity,
      }}
    >
      {children}
    </ActivitiesContext.Provider>
  );
};

export const useActivities = () => {
  const context = useContext(ActivitiesContext);
  if (!context) {
    throw new Error('useActivities must be used within ActivitiesProvider');
  }
  return context;
};
