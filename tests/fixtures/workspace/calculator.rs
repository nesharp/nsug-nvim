pub struct Calculator {
    result: f64,
}

impl Calculator {
    pub fn new() -> Self {
        Self { result: 0.0 }
    }
    
    pub fn add(&mut self, value: f64) -> &mut Self {
        self.result += value;
        self
    }
    
    pub fn multiply(&mut self, value: f64) -> &mut Self {
        self.result *= value;
        self
    }
    
    pub fn get_result(&self) -> f64 {
        self.result
    }
}
